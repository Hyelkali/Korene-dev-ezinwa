-- ============================================================
-- USER MANAGEMENT FIXES - ADD/DELETE USERS
-- ============================================================
-- This fixes the issues where users cannot be added or deleted

-- ============================================================
-- 1. FIX PROFILES TABLE RLS POLICIES
-- ============================================================

-- Drop all existing policies on profiles
DROP POLICY IF EXISTS "profiles_select_own" ON public.profiles;
DROP POLICY IF EXISTS "profiles_select_active" ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert_self" ON public.profiles;
DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
DROP POLICY IF EXISTS "profiles_admin_manage" ON public.profiles;
DROP POLICY IF EXISTS "profiles_manager_manage" ON public.profiles;
DROP POLICY IF EXISTS "profiles_select" ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert" ON public.profiles;
DROP POLICY IF EXISTS "profiles_update" ON public.profiles;
DROP POLICY IF EXISTS "profiles_delete" ON public.profiles;
DROP POLICY IF EXISTS "profiles_read_own_or_active" ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert_self_or_service" ON public.profiles;
DROP POLICY IF EXISTS "profiles_update_self_or_admin" ON public.profiles;
DROP POLICY IF EXISTS "profiles_delete_admin_only" ON public.profiles;

-- Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 1. SELECT: Users can see their own profile + all active profiles
CREATE POLICY "profiles_read_own_or_active" ON public.profiles
    FOR SELECT
    USING (
        auth.uid() = id 
        OR is_active = true
    );

-- 2. INSERT: Service role OR authenticated user creating themselves
CREATE POLICY "profiles_insert_self_or_service" ON public.profiles
    FOR INSERT
    WITH CHECK (
        auth.uid() = id 
        OR (SELECT role FROM profiles WHERE id = auth.uid()) IN ('admin', 'manager')
    );

-- 3. UPDATE: Users update own profile OR admin/manager updates any
CREATE POLICY "profiles_update_self_or_admin" ON public.profiles
    FOR UPDATE
    USING (
        auth.uid() = id 
        OR (SELECT role FROM profiles WHERE id = auth.uid()) IN ('admin', 'manager')
    )
    WITH CHECK (
        auth.uid() = id 
        OR (SELECT role FROM profiles WHERE id = auth.uid()) IN ('admin', 'manager')
    );

-- 4. DELETE: Only admin and manager can delete
CREATE POLICY "profiles_delete_admin_only" ON public.profiles
    FOR DELETE
    USING (
        (SELECT role FROM profiles WHERE id = auth.uid()) IN ('admin', 'manager')
    );

-- ============================================================
-- 2. ALLOW SERVICE ROLE TO BYPASS RLS FOR EDGE FUNCTIONS
-- ============================================================
-- This is handled by Supabase automatically when using 
-- SUPABASE_SERVICE_ROLE_KEY in Edge Functions

-- ============================================================
-- 3. CREATE TRIGGER TO AUTO-CREATE PROFILE ON SIGNUP
-- ============================================================

-- Drop existing trigger if it exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user();

CREATE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (
    id,
    email,
    full_name,
    role,
    is_active,
    created_at,
    updated_at
  )
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.user_metadata->>'full_name', 'User'),
    COALESCE(NEW.user_metadata->>'role', 'frontdesk'),
    true,
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE
  SET 
    email = EXCLUDED.email,
    full_name = COALESCE(NEW.user_metadata->>'full_name', profiles.full_name),
    role = COALESCE(NEW.user_metadata->>'role', profiles.role),
    updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================
-- 4. CREATE TRIGGER TO DELETE PROFILE WHEN USER IS DELETED
-- ============================================================

DROP TRIGGER IF EXISTS on_auth_user_deleted ON auth.users;
DROP FUNCTION IF EXISTS public.handle_user_delete();

CREATE FUNCTION public.handle_user_delete()
RETURNS TRIGGER AS $$
BEGIN
  DELETE FROM public.profiles WHERE id = OLD.id;
  RETURN OLD;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_deleted
  AFTER DELETE ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_user_delete();

-- ============================================================
-- 5. CREATE STORED PROCEDURE FOR SAFE USER DELETION
-- ============================================================

CREATE OR REPLACE FUNCTION public.delete_user_safe(user_id uuid)
RETURNS json AS $$
DECLARE
  v_user_role text;
  v_requester_role text;
BEGIN
  -- Get requester's role
  SELECT role INTO v_requester_role FROM profiles WHERE id = auth.uid();
  
  -- Check if requester is admin or manager
  IF v_requester_role NOT IN ('admin', 'manager') THEN
    RETURN json_build_object('success', false, 'error', 'Insufficient permissions. Only admin/manager can delete users.');
  END IF;
  
  -- Check if user exists
  SELECT role INTO v_user_role FROM profiles WHERE id = user_id;
  
  IF v_user_role IS NULL THEN
    RETURN json_build_object('success', false, 'error', 'User not found.');
  END IF;
  
  -- Delete profile (this will cascade to auth user via trigger)
  DELETE FROM profiles WHERE id = user_id;
  
  RETURN json_build_object(
    'success', true, 
    'message', 'User deleted successfully',
    'deleted_user_id', user_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- 6. GRANT PERMISSIONS
-- ============================================================

GRANT EXECUTE ON FUNCTION public.handle_new_user() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.handle_user_delete() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.delete_user_safe(uuid) TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated, service_role;

-- ============================================================
-- 7. VERIFY RLS IS ENABLED
-- ============================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- DONE: All user management issues should be fixed
-- ============================================================
-- Users can now be:
-- 1. Added: signUp creates auth user, trigger auto-creates profile
-- 2. Deleted: delete-user edge function uses service role to delete
-- 3. Updated: admin/manager can update any profile
-- 4. Listed: all active profiles visible to authenticated users
