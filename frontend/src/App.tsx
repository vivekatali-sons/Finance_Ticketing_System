import { Routes, Route, Navigate } from 'react-router'
import { useAuth } from '@/context/AuthContext'
import { AppLayout } from '@/components/layout/AppLayout'
import { LoginPage } from '@/pages/LoginPage'
import { DashboardPage } from '@/pages/DashboardPage'
import { TicketListPage } from '@/pages/TicketListPage'
import { TicketCreatePage } from '@/pages/TicketCreatePage'
import { TicketDetailPage } from '@/pages/TicketDetailPage'
import { UnassignedPage } from '@/pages/UnassignedPage'
import { UnassignedDetailPage } from '@/pages/UnassignedDetailPage'
import { ArchivePage } from '@/pages/ArchivePage'
import { SLAManagementPage } from '@/pages/SLAManagementPage'
import { UserManagementPage } from '@/pages/UserManagementPage'
import { BusinessUnitsPage } from '@/pages/BusinessUnitsPage'
import { MyTasksPage } from '@/pages/MyTasksPage'
import { TaskDetailPage } from '@/pages/TaskDetailPage'
import { MyApprovalsPage } from '@/pages/MyApprovalsPage'
import { AllTasksPage } from '@/pages/AllTasksPage'
import { AllApprovalsPage } from '@/pages/AllApprovalsPage'
import { ReportsPage } from '@/pages/ReportsPage'
import { SettingsPage } from '@/pages/SettingsPage'
import { AuthCallbackPage } from '@/pages/AuthCallbackPage'

function ProtectedRoute({ children }: { children: React.ReactNode }) {
  const { isAuthenticated } = useAuth()
  if (!isAuthenticated) return <Navigate to="/login" replace />
  return <>{children}</>
}

// The best page to send a user to: the dashboard if they can see it, else their
// tickets, else their tasks. Avoids dumping a non-dashboard role (e.g. Assignee, who
// has no dashboard.view) onto a dashboard the backend now 403s.
function landingFor(hasPermission: (p: string) => boolean): string {
  if (hasPermission('dashboard.view')) return '/dashboard'
  if (hasPermission('tickets.view_all')) return '/tickets'
  if (hasPermission('tasks.view')) return '/my-tasks'
  return '/tickets'
}

function LandingRedirect() {
  const { hasPermission, user } = useAuth()
  return <Navigate to={user?.role === 'Admin' ? '/dashboard' : landingFor(hasPermission)} replace />
}

function PermissionRoute({ perms, children }: { perms: string[]; children: React.ReactNode }) {
  const { hasPermission, user } = useAuth()
  if (user?.role === 'Admin') return <>{children}</>
  const allowed = perms.some(p => hasPermission(p))
  if (!allowed) return <LandingRedirect />
  return <>{children}</>
}

function AdminRoute({ children }: { children: React.ReactNode }) {
  const { user } = useAuth()
  if (user?.role !== 'Admin') return <LandingRedirect />
  return <>{children}</>
}

function App() {
  const { isAuthenticated } = useAuth()

  return (
    <Routes>
      <Route path="/login" element={isAuthenticated ? <LandingRedirect /> : <LoginPage mode="portal" />} />
      <Route path="/admin" element={isAuthenticated ? <LandingRedirect /> : <LoginPage mode="admin" />} />
      <Route path="/auth" element={isAuthenticated ? <LandingRedirect /> : <AuthCallbackPage />} />
      <Route
        element={
          <ProtectedRoute>
            <AppLayout />
          </ProtectedRoute>
        }
      >
        <Route path="/dashboard" element={<PermissionRoute perms={['dashboard.view']}><DashboardPage /></PermissionRoute>} />
        {/* `key` per route variant forces React to remount the component when
            switching between All Tickets and Unassigned, so state defaults
            (activeTab=In Progress + dateFrom=Jan 1 vs activeTab=All + no date)
            don't leak across the boundary. */}
        <Route path="/tickets" element={<TicketListPage key="tickets-all" />} />
        <Route path="/tickets/create" element={<PermissionRoute perms={['tickets.create']}><TicketCreatePage /></PermissionRoute>} />
        <Route path="/tickets/:id" element={<TicketDetailPage />} />
        <Route path="/unassigned" element={<PermissionRoute perms={['tickets.triage']}><UnassignedPage /></PermissionRoute>} />
        <Route path="/unassigned/:id" element={<PermissionRoute perms={['tickets.triage']}><UnassignedDetailPage /></PermissionRoute>} />
        <Route path="/archive" element={<PermissionRoute perms={['tickets.archive']}><ArchivePage /></PermissionRoute>} />
        <Route path="/my-tasks" element={<MyTasksPage />} />
        <Route path="/tasks/:taskId" element={<TaskDetailPage />} />
        <Route path="/my-approvals" element={<MyApprovalsPage />} />
        {/* Admin-only org-wide views (separate from the personal My Tasks / My Approvals) */}
        <Route path="/all-tasks" element={<AdminRoute><AllTasksPage /></AdminRoute>} />
        <Route path="/all-approvals" element={<AdminRoute><AllApprovalsPage /></AdminRoute>} />
        <Route path="/reports" element={<PermissionRoute perms={['reports.view']}><ReportsPage /></PermissionRoute>} />
        <Route path="/sla" element={<PermissionRoute perms={['sla.view', 'sla.manage']}><SLAManagementPage /></PermissionRoute>} />
        <Route path="/users" element={<PermissionRoute perms={['users.view', 'roles.view']}><UserManagementPage /></PermissionRoute>} />
        <Route path="/roles" element={<PermissionRoute perms={['users.view', 'roles.view']}><UserManagementPage /></PermissionRoute>} />
        <Route path="/admin/business-units" element={<AdminRoute><BusinessUnitsPage /></AdminRoute>} />
        <Route path="/settings" element={<AdminRoute><SettingsPage /></AdminRoute>} />
      </Route>
      <Route path="*" element={isAuthenticated ? <LandingRedirect /> : <Navigate to="/login" replace />} />
    </Routes>
  )
}

export default App
