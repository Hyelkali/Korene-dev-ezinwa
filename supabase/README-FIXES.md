# Database Fixes - Quick Start

## Prerequisites

- Access to Supabase dashboard
- `00-complete-setup.sql` already executed
- Admin access to the database

## Steps to Apply All Fixes

### 1. Open Supabase SQL Editor
- Go to your Supabase project
- Click "SQL Editor" on the left sidebar
- Click "New Query"

### 2. Run the Fixes
```bash
# Option A: Copy-paste the entire file
# Open supabase/01-comprehensive-fixes.sql
# Copy all contents
# Paste into SQL Editor
# Click "Run"

# Option B: Run from command line (requires psql)
# psql -h <host> -U postgres -d postgres -f supabase/01-comprehensive-fixes.sql
```

### 3. Verify Execution
The output should show completion messages:
```
Cleanup complete (from cleanup step)
Core tables created
Profiles_select policy created
... etc ...
All RLS policies and triggers created
```

If you see errors:
- Check that `00-complete-setup.sql` was run first
- Verify you're connected to the correct database
- Check that all table names match (case-sensitive in some databases)

### 4. Test the Fixes

#### Quick Test - Check RLS Policies
```sql
-- View all policies
SELECT policyname, tablename FROM pg_policies WHERE schemaname = 'public';

-- View triggers
SELECT * FROM pg_triggers WHERE not tgisinternal;
```

#### Functional Test
1. Create a test user account
2. Try creating an appointment
3. Try logging out and logging back in
4. Verify browser back button doesn't go to dashboard

---

## What Each Fix Does

### Profiles RLS
- Users can read/update their own profile
- Managers/admins can delete staff

### Patients RLS  
- Frontdesk, doctors, managers can create
- Frontdesk/admin can delete
- Everyone can read

### Appointments RLS
- Doctors/frontdesk can create
- Managers/admin can delete
- Everyone can read/update status

### Dispensing RLS
- Frontdesk/manager/admin can create
- Everyone can read

### Inventory RLS
- Only admin/manager can update
- Everyone can read

### Triggers
- `handle_new_user`: Creates profile when user signs up
- `update_profiles_updated_at`: Tracks profile changes

---

## Troubleshooting

### "Permission denied for schema public"
- You need admin/superuser privileges
- Contact your Supabase project owner

### "relation does not exist"
- Make sure `00-complete-setup.sql` was run first
- Check table names are spelled correctly

### "Policy already exists"
- This is normal - the script drops old policies first
- Just re-run the entire script

### Login still hanging
- Make sure all SQL fixes were applied
- Clear browser cache and try again
- Check that triggers were created: `SELECT * FROM pg_triggers WHERE trigger_name LIKE '%user%'`

### Appointment insert still failing
- Verify profiles RLS was applied
- Check doctor_id exists in profiles table with role='doctor'
- Check that your user can read from appointments table

---

## File Structure

```
supabase/
├── 00-complete-setup.sql         ← Run FIRST (creates all tables)
├── 01-comprehensive-fixes.sql    ← Run SECOND (fixes all RLS/triggers)
├── README-FIXES.md              ← This file
└── schema/                       ← Individual table definitions (reference only)
```

## Next Steps After Fixes

1. **Verify no errors in logs** - Check application console
2. **Test each role** - Doctor, frontdesk, admin, manager
3. **Test CRUD operations** - Create, read, update, delete
4. **Test integrations** - Appointments, notifications, messages
5. **Monitor performance** - Check query speeds, especially with RLS

---

## Support

If fixes don't work:
1. Check `FIXES-APPLIED.md` for detailed explanations
2. Review error messages in Supabase dashboard
3. Verify table/column names match exactly
4. Check role constraints (users must have valid role in profiles table)

## Rollback

To rollback a fix, you can:
- Drop individual policies: `DROP POLICY "policy_name" ON "table_name"`
- Drop triggers: `DROP TRIGGER "trigger_name" ON "table_name"`
- Or re-run the complete setup if issues persist

Recommend keeping backups of your database before applying fixes.
