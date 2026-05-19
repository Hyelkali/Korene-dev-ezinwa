# User Management - Quick Setup Checklist

## ✅ What's Done (Auto)
- [x] Environment variables added (VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY)
- [x] Code updated (UsersPage.tsx with better create/delete logic)
- [x] SQL fixes created (02-user-management-fixes.sql)
- [x] Documentation complete

## ⏳ What You Need to Do (Manual)

### 1. Run SQL in Supabase Dashboard
- [ ] Go to https://app.supabase.com
- [ ] Select your project
- [ ] Click "SQL Editor" (left sidebar)
- [ ] Click "New Query"
- [ ] Open file: `supabase/02-user-management-fixes.sql`
- [ ] Copy entire contents
- [ ] Paste into SQL Editor
- [ ] Click "Run" (Ctrl+Enter)
- [ ] ✓ Check: No errors in output (should see "successfully")

### 2. Verify Environment Variables
- [ ] Open project Settings (gear icon, top right)
- [ ] Click "Vars" tab
- [ ] Confirm `VITE_SUPABASE_URL` is set
- [ ] Confirm `VITE_SUPABASE_ANON_KEY` is set
- [ ] ✓ If missing, add them from Supabase project settings

### 3. Clear Browser Cache
- [ ] Press Ctrl+Shift+R (Windows) or Cmd+Shift+R (Mac)
- [ ] Or: DevTools (F12) → right-click refresh → "Empty cache & hard refresh"

### 4. Test Add User
- [ ] Go to `/manager/users` in your app
- [ ] Click "Add Staff" button
- [ ] Fill form:
  - Full Name: "John Doe"
  - Email: "john@example.com"
  - Password: "SecurePass123"
  - Role: "frontdesk"
- [ ] Click "Create User"
- [ ] ✓ Success message appears
- [ ] ✓ New user visible in list

### 5. Test Delete User
- [ ] In users list, hover over a user
- [ ] Click trash/delete icon
- [ ] Confirm delete in modal
- [ ] ✓ Success message appears
- [ ] ✓ User removed from list

### 6. Monitor Console
- [ ] Open DevTools (F12)
- [ ] Go to Console tab
- [ ] Look for `[v0]` log messages
- [ ] These show what's happening in create/delete flow
- [ ] ✓ No errors should appear

## 🐛 If Something Goes Wrong

### "Missing required environment variables"
- [ ] Go to Settings → Vars
- [ ] Add the two variables from Supabase
- [ ] Wait 1 minute
- [ ] Hard refresh browser (Ctrl+Shift+R)

### "Failed to create user"
- [ ] Check email isn't already registered
- [ ] Try different email
- [ ] Check console (F12) for `[v0]` error logs

### "Failed to delete user"
- [ ] Run the SQL file again
- [ ] Make sure you're logged in as admin/manager
- [ ] Check console (F12) for errors

### RLS Policy Errors
- [ ] Verify SQL ran without errors
- [ ] Go to Supabase Dashboard
- [ ] Check Authentication → Row Level Security
- [ ] Should see 4 policies on "profiles" table

## 📋 Files Modified

| File | Changes |
|------|---------|
| `src/pages/manager/UsersPage.tsx` | Create/delete with better errors |
| `supabase/02-user-management-fixes.sql` | RLS policies + triggers |
| `USER-MANAGEMENT-FIXES.md` | Full documentation |
| `.env.project` | Auto-set env vars |

## 🎯 Success Criteria

✅ All complete when:
1. SQL runs without errors
2. Environment variables visible in Settings → Vars
3. Can create a new user in `/manager/users`
4. Can delete a user in `/manager/users`
5. Both show success messages
6. No errors in browser console

---

**Time needed**: ~5 minutes (mostly waiting for SQL to run)

**Need help?** Check `USER-MANAGEMENT-FIXES.md` for detailed troubleshooting
