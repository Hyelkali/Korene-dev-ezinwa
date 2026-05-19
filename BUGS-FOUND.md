# Bugs Found and Fixed

## 1. CaseNotesPage - Missing onError handler in deleteMutation
**File:** `src/pages/doctor/CaseNotesPage.tsx` (line 385)
**Issue:** The `deleteMutation` is missing an `onError` handler
**Impact:** Users won't see error messages when deleting case notes fails
**Fix:** Add proper error notification

## 2. ChatPage - Potential null reference in message content slicing
**File:** `src/pages/chat/ChatPage.tsx` (line 188-190)
**Issue:** `replyingTo.content` could be null/undefined but is used without null check
**Impact:** Could crash when replying to messages with no content
**Fix:** Add null coalescing operator

## 3. ChatPage - Missing notification invalidation on successful message send
**File:** `src/pages/chat/ChatPage.tsx` (line 207)
**Issue:** Query invalidation doesn't include the queryKey profile.id in proper format
**Impact:** Stale data could be displayed
**Fix:** Use proper query key format with profile?.id

## 4. CaseNotesPage - Validation bypass - outstanding_bill not validated
**File:** `src/pages/doctor/CaseNotesPage.tsx` (line 341)
**Issue:** outstanding_bill can be any string but parseFloat() silently fails
**Impact:** Invalid data saved to database
**Fix:** Add validation in schema

## 5. NotificationBell - Missing unsubscribe on channel
**File:** `src/components/layout/NotificationBell.tsx` (line 91)
**Issue:** Subscription channel is never unsubscribed, causing memory leak
**Impact:** Memory leak and multiple subscriptions accumulate
**Fix:** Return cleanup function to unsubscribe channel

## 6. NotificationBell - Polling interval never cleared
**File:** `src/components/layout/NotificationBell.tsx` (line 94)
**Issue:** setInterval is created but never cleared on unmount
**Impact:** Memory leak and API calls after component unmounts
**Fix:** Return cleanup to clear interval

## 7. CaseNotesPage - CVF upload silently fails
**File:** `src/pages/doctor/CaseNotesPage.tsx` (line 300)
**Issue:** uploadCvfFile returns null on error but doesn't notify user
**Impact:** Users don't know file upload failed
**Fix:** Throw error instead of returning null

## 8. ChatPage - File storage error message misleading
**File:** `src/pages/chat/ChatPage.tsx` (line 171-174)
**Issue:** Error check only looks for 'bucket' in message, other storage errors not properly handled
**Impact:** Generic errors shown as bucket not found
**Fix:** Use proper error code checking

## 9. CaseNotesPage - Query key format issue
**File:** `src/pages/doctor/CaseNotesPage.tsx` (line 373)
**Issue:** Query invalidation uses ['case-notes'] but query key is ['case-notes', profile?.id]
**Impact:** Cache won't be properly invalidated, stale data displayed
**Fix:** Include profile?.id in invalidation

## 10. NotificationBell - Race condition in realtime subscription
**File:** `src/components/layout/NotificationBell.tsx` (line 78-79)
**Issue:** Using async getUser() inside callback, but already have user context available
**Impact:** Potential race condition and unnecessary API calls
**Fix:** Use user from closure or pass through context

