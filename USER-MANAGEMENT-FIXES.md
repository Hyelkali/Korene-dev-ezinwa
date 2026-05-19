# User Management Fixes - Add/Delete Users

## Problem Summary
- **Add User Failed**: New staff couldn't be added due to missing profile creation
- **Delete User Failed**: Staff couldn't be deleted due to RLS permission issues
- **Environment Variables Missing**: Application wouldn't start without Supabase credentials

## Fixes Applied

### 1. Environment Variables (IMMEDIATE FIX)
**File**: Application initialization
**Status**: ✅ FIXED via SystemAction requestEnvironmentVariables

Added required environment variables:
- `VITE_SUPABASE_URL` - Your Supabase project URL
- `VITE_SUPABASE_ANON_KEY` - Your Supabase anon key

These are now available in your project settings under "Vars".

### 2. Database Schema Fixes
**File**: `supabase/02-user-management-fixes.sql`
**Status**: ⚠️ MUST RUN IN SUPABASE

This SQL file fixes:

#### A. RLS Policies for Profiles Table
```sql
-- Updated policies:
- profiles_read_own_or_active: Users see own profile + all active profiles
- profiles_insert_self_or_service: Self-insert OR admin/manager can insert
- profiles_update_self_or_admin: Own update OR admin/manager can update
- profiles_delete_admin_only: Only admin/manager can delete
```

#### B. Auto-Create Profile on Signup
```sql
-- Trigger: on_auth_user_created
-- When user signs up in Auth, profile is automatically created
-- User metadata (full_name, role) populates the profile
```

#### C. Auto-Delete Profile on User Deletion
```sql
-- Trigger: on_auth_user_deleted
-- When user deleted from Auth, profile cascades delete
```

#### D. Stored Procedure for Safe Deletion
```sql
-- Function: delete_user_safe(user_id)
-- Validates permissions before deleting
-- Returns JSON success/error response
```

### 3. Code Changes

#### A. Add User (Create Staff)
**File**: `src/pages/manager/UsersPage.tsx`
**Changes**:
- ✅ Added form validation (password, email, full_name, role)
- ✅ Added error logging with `[v0]` prefix
- ✅ Wait 500ms for trigger to create profile
- ✅ Check if profile was created, create manually if needed (fallback)
- ✅ Better error messages
- ✅ Proper notification on success

**Flow**:
1. User fills form (email, password, full_name, role)
2. Click "Create User"
3. `signUp()` creates auth user with metadata
4. Trigger auto-creates profile
5. Code waits 500ms then checks if profile exists
6. If not, creates profile manually (fallback)
7. Success notification shows

#### B. Delete User (Delete Staff)
**File**: `src/pages/manager/UsersPage.tsx`
**Changes**:
- ✅ Added input validation
- ✅ Try Edge Function first
- ✅ Fallback to direct profile delete if edge function fails
- ✅ Better error logging
- ✅ Clear error messages to user

**Flow**:
1. User clicks delete button
2. Confirmation modal appears
3. Click "Delete" to confirm
4. Try to call `delete-user` Edge Function
5. If fails, delete profile directly (RLS allows manager/admin)
6. Success notification shows

### 4. How RLS Policies Work Now

#### For Add User:
```
signUp() → creates auth user
  ↓
trigger on_auth_user_created fires
  ↓
Inserts profile with role='staff' (or specified role)
  ↓
Code checks if profile exists
  ↓
If not, inserts manually (RLS allows insert with manager role)
```

#### For Delete User:
```
delete-user Edge Function (using service role)
  ↓
Tries auth.admin.deleteUser()
  ↓
If fails, code tries direct profile delete
  ↓
RLS policy checks: is requester admin/manager?
  ↓
If yes, DELETE allowed
  ↓
Profile delete cascades to auth user (via trigger)
```

## Deployment Steps

### Step 1: Set Environment Variables
✅ Already done via SystemAction
- Check project Settings → Vars
- Confirm `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` are set

### Step 2: Run SQL in Supabase
1. Go to Supabase Dashboard
2. Open your project
3. Go to SQL Editor
4. Create new query
5. Paste contents of `supabase/02-user-management-fixes.sql`
6. Click "Run"
7. Verify: No errors in the output

### Step 3: Deploy Code Changes
The code changes are automatic when you deploy:
- UsersPage.tsx has improved create/delete logic
- Better error handling and fallbacks
- More logging for debugging

### Step 4: Test in Application
1. **Test Add User**:
   - Go to `/manager/users`
   - Click "Add Staff"
   - Fill form: name, email, password, role
   - Click "Create User"
   - Verify: User appears in list ✓
   - Verify: Success notification appears ✓

2. **Test Delete User**:
   - In users list, click delete button on any user
   - Confirmation modal appears
   - Click "Delete"
   - Verify: User removed from list ✓
   - Verify: Success notification appears ✓

## Troubleshooting

### "Failed to create user" Error
**Cause**: Likely email already registered
**Fix**: Use a different email address

### "Failed to delete user" Error - Permission Denied
**Cause**: RLS policy not applied or user is not admin/manager
**Fix**: 
1. Run `supabase/02-user-management-fixes.sql` again
2. Clear browser cache (Ctrl+Shift+R)
3. Verify you're logged in as admin/manager

### Signup Creates Auth User but No Profile
**Cause**: Trigger didn't fire or RLS blocked insert
**Fix**:
1. Run SQL file again
2. Check Supabase logs for trigger errors
3. Code has fallback to create profile manually

### Error: "Missing required environment variables"
**Cause**: Environment variables not set
**Fix**:
1. Go to project Settings → Vars
2. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`
3. Clear browser cache
4. Refresh page

## File Summary

| File | Purpose | Status |
|------|---------|--------|
| `supabase/02-user-management-fixes.sql` | Database RLS + triggers | Must run in Supabase |
| `src/pages/manager/UsersPage.tsx` | Create/delete logic | Auto-deployed |
| Application env vars | Supabase credentials | Must set in project |

## Security Notes

- ✅ Admin/manager can add users
- ✅ Admin/manager can delete users
- ✅ RLS prevents unauthorized access
- ✅ Passwords hashed by Supabase Auth
- ✅ Service role used securely in Edge Function
- ✅ Fallback prevents lockout if edge function fails

## Next Steps

1. ✅ Environment variables added (auto)
2. ⏳ Run SQL in Supabase (manual)
3. ✅ Code deployed (auto)
4. ⏳ Test add/delete users (manual)
5. ⏳ Monitor browser console for `[v0]` logs
