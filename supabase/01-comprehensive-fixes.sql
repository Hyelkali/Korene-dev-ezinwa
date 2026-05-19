-- =====================================================
-- COMPREHENSIVE BUG FIXES FOR EYE CLINIC PWA
-- Run this in Supabase SQL Editor AFTER 00-complete-setup.sql
-- =====================================================

-- =====================================================
-- FIX 1: Profiles Table RLS - Allow all operations
-- =====================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "profiles_select" ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert" ON public.profiles;
DROP POLICY IF EXISTS "profiles_update" ON public.profiles;
DROP POLICY IF EXISTS "profiles_delete" ON public.profiles;

-- SELECT: Users can see their own profile
CREATE POLICY "profiles_select" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

-- INSERT: Service role or authenticated users can insert
CREATE POLICY "profiles_insert" ON public.profiles
  FOR INSERT WITH CHECK (true);

-- UPDATE: Users can update their own profile
CREATE POLICY "profiles_update" ON public.profiles
  FOR UPDATE USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- DELETE: Managers and admins can delete
CREATE POLICY "profiles_delete" ON public.profiles
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- =====================================================
-- FIX 2: Patients Table RLS - Allow CRUD for frontdesk/admin
-- =====================================================

ALTER TABLE public.patients ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "patients_select" ON public.patients;
DROP POLICY IF EXISTS "patients_insert" ON public.patients;
DROP POLICY IF EXISTS "patients_update" ON public.patients;
DROP POLICY IF EXISTS "patients_delete" ON public.patients;

-- SELECT: All authenticated users can read
CREATE POLICY "patients_select" ON public.patients
  FOR SELECT USING (auth.role() = 'authenticated');

-- INSERT: Frontdesk, doctor, admin, manager can create
CREATE POLICY "patients_insert" ON public.patients
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'doctor', 'admin', 'manager')
    )
  );

-- UPDATE: Frontdesk, doctor, admin, manager can update
CREATE POLICY "patients_update" ON public.patients
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'doctor', 'admin', 'manager')
    )
  );

-- DELETE: Only frontdesk and admin can delete
CREATE POLICY "patients_delete" ON public.patients
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'admin')
    )
  );

-- =====================================================
-- FIX 3: Appointments Table RLS - Fix insert/update issues
-- =====================================================

ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "appointments_select" ON public.appointments;
DROP POLICY IF EXISTS "appointments_insert" ON public.appointments;
DROP POLICY IF EXISTS "appointments_update" ON public.appointments;
DROP POLICY IF EXISTS "appointments_delete" ON public.appointments;

-- SELECT: All authenticated users
CREATE POLICY "appointments_select" ON public.appointments
  FOR SELECT USING (auth.role() = 'authenticated');

-- INSERT: Doctors, frontdesk, managers, admins can create
CREATE POLICY "appointments_insert" ON public.appointments
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('doctor', 'frontdesk', 'manager', 'admin')
    )
  );

-- UPDATE: Doctors and frontdesk can update status
CREATE POLICY "appointments_update" ON public.appointments
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('doctor', 'frontdesk', 'manager', 'admin')
    )
  );

-- DELETE: Managers and admins can delete
CREATE POLICY "appointments_delete" ON public.appointments
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- =====================================================
-- FIX 4: Case Notes RLS - Doctor access
-- =====================================================

ALTER TABLE public.case_notes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "case_notes_select" ON public.case_notes;
DROP POLICY IF EXISTS "case_notes_insert" ON public.case_notes;
DROP POLICY IF EXISTS "case_notes_update" ON public.case_notes;
DROP POLICY IF EXISTS "case_notes_delete" ON public.case_notes;

-- SELECT: Doctors, manager, admin
CREATE POLICY "case_notes_select" ON public.case_notes
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('doctor', 'manager', 'admin')
    )
  );

-- INSERT: Doctors can create
CREATE POLICY "case_notes_insert" ON public.case_notes
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role = 'doctor'
    )
  );

-- UPDATE: Own doctor can update
CREATE POLICY "case_notes_update" ON public.case_notes
  FOR UPDATE USING (
    doctor_id = auth.uid() OR
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- DELETE: Manager and admin only
CREATE POLICY "case_notes_delete" ON public.case_notes
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- =====================================================
-- FIX 5: Prescriptions Table RLS
-- =====================================================

ALTER TABLE public.prescriptions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "prescriptions_select" ON public.prescriptions;
DROP POLICY IF EXISTS "prescriptions_insert" ON public.prescriptions;
DROP POLICY IF EXISTS "prescriptions_update" ON public.prescriptions;

-- SELECT: All authenticated
CREATE POLICY "prescriptions_select" ON public.prescriptions
  FOR SELECT USING (auth.role() = 'authenticated');

-- INSERT: Doctors only
CREATE POLICY "prescriptions_insert" ON public.prescriptions
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role = 'doctor'
    )
  );

-- UPDATE: Doctors, frontdesk, manager, admin
CREATE POLICY "prescriptions_update" ON public.prescriptions
  FOR UPDATE USING (
    doctor_id = auth.uid() OR
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'manager', 'admin')
    )
  );

-- =====================================================
-- FIX 6: Dispensing Tables RLS
-- =====================================================

ALTER TABLE public.drug_dispensing ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "drug_dispensing_select" ON public.drug_dispensing;
DROP POLICY IF EXISTS "drug_dispensing_insert" ON public.drug_dispensing;

CREATE POLICY "drug_dispensing_select" ON public.drug_dispensing
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "drug_dispensing_insert" ON public.drug_dispensing
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'manager', 'admin')
    )
  );

ALTER TABLE public.inventory_dispensing ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "inventory_dispensing_select" ON public.inventory_dispensing;
DROP POLICY IF EXISTS "inventory_dispensing_insert" ON public.inventory_dispensing;

CREATE POLICY "inventory_dispensing_select" ON public.inventory_dispensing
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "inventory_dispensing_insert" ON public.inventory_dispensing
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'manager', 'admin')
    )
  );

-- =====================================================
-- FIX 7: Glasses Orders RLS
-- =====================================================

ALTER TABLE public.glasses_orders ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "glasses_orders_select" ON public.glasses_orders;
DROP POLICY IF EXISTS "glasses_orders_insert" ON public.glasses_orders;
DROP POLICY IF EXISTS "glasses_orders_update" ON public.glasses_orders;

CREATE POLICY "glasses_orders_select" ON public.glasses_orders
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "glasses_orders_insert" ON public.glasses_orders
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'manager', 'admin')
    )
  );

CREATE POLICY "glasses_orders_update" ON public.glasses_orders
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'manager', 'admin')
    )
  );

-- =====================================================
-- FIX 8: Inventory Tables RLS - Admin only
-- =====================================================

ALTER TABLE public.drugs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "drugs_select" ON public.drugs;
DROP POLICY IF EXISTS "drugs_update" ON public.drugs;

CREATE POLICY "drugs_select" ON public.drugs
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "drugs_update" ON public.drugs
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

ALTER TABLE public.glasses_inventory ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "glasses_inventory_select" ON public.glasses_inventory;
DROP POLICY IF EXISTS "glasses_inventory_update" ON public.glasses_inventory;

CREATE POLICY "glasses_inventory_select" ON public.glasses_inventory
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "glasses_inventory_update" ON public.glasses_inventory
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

ALTER TABLE public.inventory_others ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "inventory_others_select" ON public.inventory_others;
DROP POLICY IF EXISTS "inventory_others_update" ON public.inventory_others;

CREATE POLICY "inventory_others_select" ON public.inventory_others
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "inventory_others_update" ON public.inventory_others
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- =====================================================
-- FIX 9: Payment and Financial Tables RLS
-- =====================================================

ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "payments_select" ON public.payments;
DROP POLICY IF EXISTS "payments_insert" ON public.payments;

CREATE POLICY "payments_select" ON public.payments
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "payments_insert" ON public.payments
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'admin')
    )
  );

ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "subscriptions_select" ON public.subscriptions;
DROP POLICY IF EXISTS "subscriptions_insert" ON public.subscriptions;

CREATE POLICY "subscriptions_select" ON public.subscriptions
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "subscriptions_insert" ON public.subscriptions
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('frontdesk', 'admin')
    )
  );

ALTER TABLE public.invoices ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "invoices_select" ON public.invoices;
DROP POLICY IF EXISTS "invoices_insert" ON public.invoices;

CREATE POLICY "invoices_select" ON public.invoices
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "invoices_insert" ON public.invoices
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('admin')
    )
  );

ALTER TABLE public.daily_summary ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "daily_summary_select" ON public.daily_summary;

CREATE POLICY "daily_summary_select" ON public.daily_summary
  FOR SELECT USING (auth.role() = 'authenticated');

-- =====================================================
-- FIX 10: Communications Tables RLS
-- =====================================================

ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "messages_select" ON public.messages;
DROP POLICY IF EXISTS "messages_insert" ON public.messages;
DROP POLICY IF EXISTS "messages_update" ON public.messages;

CREATE POLICY "messages_select" ON public.messages
  FOR SELECT USING (
    sender_id = auth.uid() OR receiver_id = auth.uid()
  );

CREATE POLICY "messages_insert" ON public.messages
  FOR INSERT WITH CHECK (sender_id = auth.uid());

CREATE POLICY "messages_update" ON public.messages
  FOR UPDATE USING (receiver_id = auth.uid())
  WITH CHECK (receiver_id = auth.uid());

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "notifications_select" ON public.notifications;
DROP POLICY IF EXISTS "notifications_delete" ON public.notifications;

CREATE POLICY "notifications_select" ON public.notifications
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "notifications_delete" ON public.notifications
  FOR DELETE USING (user_id = auth.uid());

-- =====================================================
-- FIX 11: Audit Logs RLS
-- =====================================================

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "audit_logs_select" ON public.audit_logs;

CREATE POLICY "audit_logs_select" ON public.audit_logs
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- =====================================================
-- FIX 12: Settings Table RLS
-- =====================================================

ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "settings_select" ON public.settings;
DROP POLICY IF EXISTS "settings_update" ON public.settings;

CREATE POLICY "settings_select" ON public.settings
  FOR SELECT USING (is_public = true OR 
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

CREATE POLICY "settings_update" ON public.settings
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role IN ('manager', 'admin')
    )
  );

-- =====================================================
-- FIX 13: Push Subscriptions RLS
-- =====================================================

ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "push_subscriptions_select" ON public.push_subscriptions;
DROP POLICY IF EXISTS "push_subscriptions_insert" ON public.push_subscriptions;

CREATE POLICY "push_subscriptions_select" ON public.push_subscriptions
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "push_subscriptions_insert" ON public.push_subscriptions
  FOR INSERT WITH CHECK (user_id = auth.uid());

-- =====================================================
-- FIX 14: Create Missing Trigger for Profile Updates
-- =====================================================

DROP TRIGGER IF EXISTS update_profiles_updated_at ON public.profiles;
DROP FUNCTION IF EXISTS update_profiles_updated_at();

CREATE FUNCTION update_profiles_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION update_profiles_updated_at();

-- =====================================================
-- FIX 15: handle_new_user Trigger - Create profiles on signup
-- =====================================================

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS handle_new_user();

CREATE FUNCTION handle_new_user()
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
  ) VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
    COALESCE(NEW.raw_user_meta_data->>'role', 'frontdesk'),
    true,
    NOW(),
    NOW()
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION handle_new_user();

SELECT 'All RLS policies and triggers created' as status;
