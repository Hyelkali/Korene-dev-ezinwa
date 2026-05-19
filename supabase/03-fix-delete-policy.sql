-- Fix DELETE policy for profiles table
-- This allows admin and manager roles to delete any user profile

-- First, drop the problematic policy if it exists
DROP POLICY IF EXISTS "profiles_delete_admin_only" ON public.profiles;

-- Create the correct DELETE policy
-- Admin and manager can delete any profile
CREATE POLICY "profiles_delete_admin_manager" ON public.profiles
    FOR DELETE
    USING (
        (SELECT role FROM public.profiles WHERE id = auth.uid()) IN ('admin', 'manager')
    );

-- Verify RLS is enabled
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Show all policies on profiles table
SELECT schemaname, tablename, policyname, permissive, roles, qual, with_check
FROM pg_policies
WHERE tablename = 'profiles'
ORDER BY policyname;
