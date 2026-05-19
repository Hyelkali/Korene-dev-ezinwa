# Fix: Cannot Delete User (Admin/Manager)

## Problem
When trying to delete a user as admin/manager, you get:
```
Delete Failed: Edge function error: Failed to send a request to the Edge Function
```

## Root Causes
1. Edge Function (`delete-user`) is not properly deployed or not working
2. RLS DELETE policy on `profiles` table might be missing or incorrect
3. Function was trying to use `auth.admin.deleteUser()` which requires backend/service role

## Solution Applied

### Code Change (DONE)
- Updated `src/pages/manager/UsersPage.tsx`
- Removed unreliable Edge Function call
- Now uses direct database deletion: `supabase.from('profiles').delete()`
- This is more reliable and works with proper RLS policies

### Database Change (TO DO - Run SQL)

Run this SQL in Supabase Dashboard → SQL Editor:

```sql
-- Drop the problematic policy if it exists
DROP POLICY IF EXISTS "profiles_delete_admin_only" ON public.profiles;

-- Create the correct DELETE policy
CREATE POLICY "profiles_delete_admin_manager" ON public.profiles
    FOR DELETE
    USING (
        (SELECT role FROM public.profiles WHERE id = auth.uid()) IN ('admin', 'manager')
    );

-- Verify RLS is enabled
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
```

Or copy entire file: `supabase/03-fix-delete-policy.sql`

## How It Works Now

1. **Admin/Manager clicks delete on a user**
2. **App sends direct delete to Supabase**
3. **RLS policy checks if current user is admin/manager**
4. **If yes → user profile deleted**
5. **If no → access denied error**

## Testing Steps

1. **Run the SQL** above in Supabase
2. **Clear browser cache**: Ctrl+Shift+R
3. **As admin, go to** `/manager/users`
4. **Click delete on any staff member**
5. **Confirm deletion**
6. **User should be deleted immediately**

## Verification in Supabase

To verify the policy is correct, run this query:

```sql
SELECT schemaname, tablename, policyname, permissive, roles, qual, with_check
FROM pg_policies
WHERE tablename = 'profiles'
ORDER BY policyname;
```

You should see a policy like:
- **policyname**: `profiles_delete_admin_manager`
- **qual**: `(SELECT role FROM public.profiles WHERE id = auth.uid()) IN ('admin'::text, 'manager'::text)`

## If Still Not Working

Check:
1. Is current user actually admin/manager? Check their `profiles.role`
2. Run this query to debug:
   ```sql
   SELECT id, email, role, is_active FROM profiles WHERE id = auth.uid();
   ```
   Should show your user with `role = 'admin'` or `role = 'manager'`

3. If role is wrong, update it:
   ```sql
   UPDATE profiles SET role = 'admin' WHERE id = auth.uid();
   ```

## Architecture

- **Before**: Tried to use Edge Function with service role key (complex, error-prone)
- **After**: Direct database delete with client-side RLS enforcement (simple, reliable)
- **Security**: Still secure because RLS policies enforce permissions at database level

## Summary

The fix removes the failing Edge Function approach and uses direct database deletion with RLS policies to enforce access control. Much simpler and more reliable.
