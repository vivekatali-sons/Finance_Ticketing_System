import { Routes, Route, Navigate } from 'react-router'
import { useAuth } from '@/context/AuthContext'
import { AppLayout } from '@/components/layout/AppLayout'
import { LoginPage } from '@/pages/LoginPage'
import { DashboardPage } from '@/pages/DashboardPage'
import { TicketListPage } from '@/pages/TicketListPage'
import { TicketCreatePage } from '@/pages/TicketCreatePage'
import { TicketDetailPage } from '@/pages/TicketDetailPage'
import { SLAManagementPage } from '@/pages/SLAManagementPage'
import { UserManagementPage } from '@/pages/UserManagementPage'
import { BusinessUnitsPage } from '@/pages/BusinessUnitsPage'
import { MyTasksPage } from '@/pages/MyTasksPage'
import { ReportsPage } from '@/pages/ReportsPage'
import { SettingsPage } from '@/pages/SettingsPage'
import { AuthCallbackPage } from '@/pages/AuthCallbackPage'

function ProtectedRoute({ children }: { children: React.ReactNode }) {
  const { isAuthenticated } = useAuth()
  if (!isAuthenticated) return <Navigate to="/login" replace />
  return <>{children}</>
}

function PermissionRoute({ perms, children }: { perms: string[]; children: React.ReactNode }) {
  const { hasPermission, user } = useAuth()
  if (user?.role === 'Admin') return <>{children}</>
  const allowed = perms.some(p => hasPermission(p))
  if (!allowed) return <Navigate to="/dashboard" replace />
  return <>{children}</>
}

function AdminRoute({ children }: { children: React.ReactNode }) {
  const { user } = useAuth()
  if (user?.role !== 'Admin') return <Navigate to="/dashboard" replace />
  return <>{children}</>
}

function App() {
  const { isAuthenticated } = useAuth()

  return (
    <Routes>
      <Route path="/login" element={isAuthenticated ? <Navigate to="/dashboard" replace /> : <LoginPage mode="portal" />} />
      <Route path="/admin" element={isAuthenticated ? <Navigate to="/dashboard" replace /> : <LoginPage mode="admin" />} />
      <Route path="/auth" element={isAuthenticated ? <Navigate to="/dashboard" replace /> : <AuthCallbackPage />} />
      <Route
        element={
          <ProtectedRoute>
            <AppLayout />
          </ProtectedRoute>
        }
      >
        <Route path="/dashboard" element={<DashboardPage />} />
        {/* `key` per route variant forces React to remount the component when
            switching between All Tickets and Unassigned, so state defaults
            (activeTab=In Progress + dateFrom=Jan 1 vs activeTab=All + no date)
            don't leak across the boundary. */}
        <Route path="/tickets" element={<TicketListPage key="tickets-all" />} />
        <Route path="/tickets/create" element={<PermissionRoute perms={['tickets.create']}><TicketCreatePage /></PermissionRoute>} />
        <Route path="/tickets/:id" element={<TicketDetailPage />} />
        <Route path="/my-tasks" element={<MyTasksPage />} />
        <Route path="/reports" element={<ReportsPage />} />
        <Route path="/sla" element={<PermissionRoute perms={['sla.view', 'sla.manage']}><SLAManagementPage /></PermissionRoute>} />
        <Route path="/users" element={<PermissionRoute perms={['users.view', 'roles.view']}><UserManagementPage /></PermissionRoute>} />
        <Route path="/roles" element={<PermissionRoute perms={['users.view', 'roles.view']}><UserManagementPage /></PermissionRoute>} />
        <Route path="/admin/business-units" element={<AdminRoute><BusinessUnitsPage /></AdminRoute>} />
        <Route path="/settings" element={<AdminRoute><SettingsPage /></AdminRoute>} />
      </Route>
      <Route path="*" element={<Navigate to={isAuthenticated ? '/dashboard' : '/login'} replace />} />
    </Routes>
  )
}

export default App
