import { useState, useEffect } from 'react'
import { Search, Plus, Edit2, Shield, Users, X, Info } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Avatar } from '@/components/ui/avatar'
import { Select } from '@/components/ui/select'
import { Label } from '@/components/ui/label'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { api, apiUrl } from '@/services/api'
import { useToast } from '@/components/ui/toast'

interface UserItem { userId: number; username: string; email: string; fullName: string; role: string; roleId: number; isActive: boolean; createdDate: string }
interface RoleItem { roleId: number; roleName: string; description: string; ticketScope: string; isActive: boolean; createdDate: string }
interface PermissionItem { permissionId: number; permissionKey: string; displayName: string }
interface PermissionGroup { module: string; permissions: PermissionItem[] }

const ROLE_COLORS: Record<string, 'danger' | 'info' | 'warning' | 'success' | 'muted'> = { 'Admin': 'danger', 'Manager': 'info', 'Assignee': 'success', 'BPO': 'warning', 'User': 'muted' }

function Modal({ open, onClose, title, subtitle, children, footer, wide }: { open: boolean; onClose: () => void; title: string; subtitle?: string; children: React.ReactNode; footer?: React.ReactNode; wide?: boolean }) {
  const isDark = useDarkMode()
  useBodyScrollLock(open)
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className={cn('bg-card rounded-xl w-full overflow-hidden shadow-2xl', wide ? 'max-w-[600px]' : 'max-w-[480px]')} onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div><p className="text-[15px] font-semibold text-white">{title}</p>{subtitle && <p className="text-[11px] text-white/50">{subtitle}</p>}</div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-4" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '60vh', overflowY: 'auto' }}>{children}</div>
        {footer && <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>{footer}</div>}
      </div>
    </div>
  )
}

export function UserManagementPage() {
  const [users, setUsers] = useState<UserItem[]>([])
  const [rolesList, setRolesList] = useState<RoleItem[]>([])
  const [search, setSearch] = useState('')
  const [roleFilter, setRoleFilter] = useState('')
  const [tab, setTab] = useState<'users' | 'roles'>('users')
  const isDark = useDarkMode()
  const toast = useToast()

  // User create
  const [createUser, setCreateUser] = useState(false)
  const [createUserForm, setCreateUserForm] = useState({ username: '', password: '', fullName: '', email: '', roleId: '' })

  // User edit
  const [editUser, setEditUser] = useState<UserItem | null>(null)
  const [editUserForm, setEditUserForm] = useState({ fullName: '', email: '', roleId: '', isActive: true })

  // Role create/edit
  const [createRole, setCreateRole] = useState(false)
  const [editRole, setEditRole] = useState<RoleItem | null>(null)
  const [roleForm, setRoleForm] = useState({ roleName: '', description: '', ticketScope: 'all', isActive: true })

  // Permissions
  const [allPermissionGroups, setAllPermissionGroups] = useState<PermissionGroup[]>([])
  const [selectedPermissionIds, setSelectedPermissionIds] = useState<number[]>([])

  const reloadUsers = () => {
    api.get<any>('/users?pageSize=100')
      .then(res => { if (res.data?.items) setUsers(res.data.items) })
      .catch(() => {})
  }

  const reloadRoles = () => {
    api.get<any>('/roles')
      .then(res => {
        if (res.data) setRolesList(res.data.map((r: any) => ({ roleId: r.roleId, roleName: r.roleName, description: r.description, ticketScope: r.ticketScope, isActive: r.isActive, createdDate: r.createdDate })))
      })
      .catch(() => {})
  }

  useEffect(() => {
    reloadUsers()
    reloadRoles()
    api.get<any>('/roles/permissions')
      .then(res => { const list = res.data || res; if (Array.isArray(list)) setAllPermissionGroups(list) })
      .catch(() => {})
  }, [])

  const activeRoles = rolesList.filter(r => r.isActive).map(r => ({ value: r.roleId, label: r.roleName }))

  const filtered = users.filter(u => {
    if (search && !u.fullName.toLowerCase().includes(search.toLowerCase()) && !u.email.toLowerCase().includes(search.toLowerCase())) return false
    if (roleFilter && u.role !== roleFilter) return false
    return true
  })
  const roleCounts = users.reduce((acc, u) => { acc[u.role] = (acc[u.role] || 0) + 1; return acc }, {} as Record<string, number>)

  // Toggle user active
  const toggleUserActive = async (u: UserItem) => {
    try {
      await api.post(`/users/${u.userId}/active`, { isActive: !u.isActive })
      toast.success(u.isActive ? 'User deactivated' : 'User activated')
      reloadUsers()
    } catch { toast.error('Failed to update user status') }
  }

  // Open edit user
  const openEditUser = (u: UserItem) => {
    setEditUserForm({ fullName: u.fullName, email: u.email, roleId: String(u.roleId), isActive: u.isActive })
    setEditUser(u)
  }

  // Save edit user
  const saveEditUser = async () => {
    if (!editUser) return
    try {
      await api.post(`/users/${editUser.userId}`, { email: editUserForm.email, fullName: editUserForm.fullName, roleId: Number(editUserForm.roleId), isActive: editUserForm.isActive })
      toast.success('User updated successfully')
      setEditUser(null)
      reloadUsers()
    } catch { toast.error('Failed to update user') }
  }

  // Role edit/create helpers
  const openRoleEdit = async (role: RoleItem) => {
    setRoleForm({ roleName: role.roleName, description: role.description, ticketScope: role.ticketScope, isActive: role.isActive })
    setEditRole(role)
    // Load current role permissions
    try {
      const token = localStorage.getItem('token')
      const res = await fetch(apiUrl(`/roles/${role.roleId}`), { headers: { Authorization: `Bearer ${token}` } }).then(r => r.json())
      const detail = res.data || res
      if (detail.permissionIds && Array.isArray(detail.permissionIds)) {
        setSelectedPermissionIds(detail.permissionIds)
      } else {
        setSelectedPermissionIds([])
      }
    } catch { setSelectedPermissionIds([]) }
  }

  const openRoleCreate = () => {
    setRoleForm({ roleName: '', description: '', ticketScope: 'all', isActive: true })
    setSelectedPermissionIds([])
    setCreateRole(true)
  }

  const saveRole = async () => {
    try {
      if (editRole) {
        await api.post(`/roles/${editRole.roleId}`, { roleName: roleForm.roleName, description: roleForm.description, ticketScope: roleForm.ticketScope, isActive: roleForm.isActive, permissionIds: selectedPermissionIds })
        toast.success('Role updated successfully')
        setEditRole(null)
      } else {
        await api.post('/roles', { roleName: roleForm.roleName, description: roleForm.description, ticketScope: roleForm.ticketScope, permissionIds: selectedPermissionIds })
        toast.success('Role created successfully')
        setCreateRole(false)
      }
      reloadRoles()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to save role') }
  }

  // Permission helpers
  const togglePermission = (id: number) => {
    setSelectedPermissionIds(prev => prev.includes(id) ? prev.filter(p => p !== id) : [...prev, id])
  }

  const toggleModuleAll = (group: PermissionGroup) => {
    const groupIds = group.permissions.map(p => p.permissionId)
    const allSelected = groupIds.every(id => selectedPermissionIds.includes(id))
    if (allSelected) {
      setSelectedPermissionIds(prev => prev.filter(id => !groupIds.includes(id)))
    } else {
      setSelectedPermissionIds(prev => [...new Set([...prev, ...groupIds])])
    }
  }

  const isAdminRole = (roleId: number | undefined) => roleId === 1

  const renderPermissionsSection = (disabled: boolean) => {
    if (!allPermissionGroups.length) return null
    return (
      <div className="border-t pt-4 space-y-4" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
        <Label>Permissions</Label>
        {disabled && (
          <div className="flex items-center gap-2 rounded-lg p-2.5 text-[12px]" style={{ background: isDark ? 'rgba(59,130,246,0.08)' : '#EFF6FF', color: '#3B82F6' }}>
            <Info className="h-3.5 w-3.5 shrink-0" />
            Admin role has all permissions enabled by default.
          </div>
        )}
        {allPermissionGroups.map(group => {
          const groupIds = group.permissions.map(p => p.permissionId)
          const allChecked = groupIds.every(id => selectedPermissionIds.includes(id))
          const someChecked = groupIds.some(id => selectedPermissionIds.includes(id))
          return (
            <div key={group.module} className="rounded-lg border p-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
              <label className="flex items-center gap-2 cursor-pointer mb-2">
                <input type="checkbox" checked={allChecked} ref={el => { if (el) el.indeterminate = someChecked && !allChecked }}
                  onChange={() => toggleModuleAll(group)} disabled={disabled}
                  className="h-4 w-4 accent-info cursor-pointer" />
                <span className="text-[13px] font-semibold text-foreground">{group.module}</span>
                <span className="text-[10px] text-muted-foreground">Select All</span>
              </label>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-1.5 ml-6">
                {group.permissions.map(perm => (
                  <label key={perm.permissionId} className="flex items-center gap-2 cursor-pointer">
                    <input type="checkbox" checked={selectedPermissionIds.includes(perm.permissionId)}
                      onChange={() => togglePermission(perm.permissionId)} disabled={disabled}
                      className="h-3.5 w-3.5 accent-info cursor-pointer" />
                    <span className="text-[12px] text-foreground">{perm.displayName}</span>
                  </label>
                ))}
              </div>
            </div>
          )
        })}
      </div>
    )
  }

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Users & Roles</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">{users.length} users &middot; {rolesList.length} roles</p>
        </div>
        {tab === 'users' && <Button onClick={() => { setCreateUser(true); setCreateUserForm({ username: '', password: '', fullName: '', email: '', roleId: '' }) }} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add User</Button>}
        {tab === 'roles' && <Button onClick={openRoleCreate} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add Role</Button>}
      </div>

      <div className="flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
        {[{ key: 'users' as const, label: 'Users', icon: Users }, { key: 'roles' as const, label: 'Roles & Permissions', icon: Shield }].map(t => (
          <button key={t.key} onClick={() => setTab(t.key)} className={cn('flex items-center gap-1.5 px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer', tab === t.key ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>
            <t.icon className="h-3.5 w-3.5" /> {t.label}
          </button>
        ))}
      </div>

      {/* USERS TAB */}
      {tab === 'users' && (
        <>
          <div className="flex items-center gap-3 flex-wrap">
            <div className="relative flex-1 min-w-[200px] max-w-[280px]">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
              <Input placeholder="Search users..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
            </div>
            <div className="flex items-center gap-1.5">
              {['All', 'Admin', 'Assignee', 'Manager', 'BPO'].map(r => (
                <button key={r} onClick={() => setRoleFilter(r === 'All' ? '' : r)} className={cn('px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer', (r === 'All' ? !roleFilter : roleFilter === r) ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground')}>
                  {r} {r !== 'All' && <span className="opacity-60 ml-0.5">{roleCounts[r] || 0}</span>}
                </button>
              ))}
            </div>
          </div>
          <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['#', 'User', 'Role', 'Status', 'Joined', ''].map(col => (
                      <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {filtered.map((u, i) => (
                    <tr key={u.userId} className="transition-colors duration-100 hover:bg-accent/20"
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                      <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                      <td className="py-3 px-4"><div className="flex items-center gap-3"><Avatar name={u.fullName} size="sm" /><div><p className="text-[13px] font-medium text-foreground">{u.fullName}</p><p className="text-[11px] text-muted-foreground">{u.email}</p></div></div></td>
                      <td className="py-3 px-4"><Badge variant={ROLE_COLORS[u.role] || 'muted'}>{u.role}</Badge></td>
                      <td className="py-3 px-4">
                        <button onClick={() => toggleUserActive(u)} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', u.isActive ? 'bg-success' : 'bg-muted-foreground/30')}>
                          <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', u.isActive ? 'translate-x-4' : 'translate-x-0.5')} />
                        </button>
                      </td>
                      <td className="py-3 px-4"><span className="text-[12px] text-muted-foreground tabular-nums">{new Date(u.createdDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })}</span></td>
                      <td className="py-3 px-4">
                        <div className="flex items-center gap-1">
                          <button onClick={() => openEditUser(u)} className="p-1.5 rounded-md hover:bg-accent/10 text-muted-foreground hover:text-foreground transition-colors cursor-pointer" title="Edit user"><Edit2 className="h-3.5 w-3.5" /></button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              {filtered.length} users {roleFilter && `(${roleFilter})`}
            </div>
          </Card>
        </>
      )}

      {/* ROLES TAB */}
      {tab === 'roles' && (
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                  {['#', 'Role Name', 'Description', 'Ticket Scope', 'Status', 'Created', ''].map(col => (
                    <th key={col || 'a'} className="text-left py-3 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {rolesList.map((r, i) => (
                  <tr key={r.roleId} className="transition-colors duration-100 hover:bg-accent/20 cursor-pointer" onClick={() => openRoleEdit(r)}
                    style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                    <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                    <td className="py-3 px-4">
                      <div className="flex items-center gap-2">
                        <Shield className="h-3.5 w-3.5 text-info" />
                        <Badge variant={ROLE_COLORS[r.roleName] || 'muted'}>{r.roleName}</Badge>
                      </div>
                    </td>
                    <td className="py-3 px-4 text-[12px] text-muted-foreground max-w-[250px]">{r.description}</td>
                    <td className="py-3 px-4"><Badge variant={r.ticketScope === 'all' ? 'info' : 'muted'}>{r.ticketScope === 'all' ? 'All Tickets' : 'Own Only'}</Badge></td>
                    <td className="py-3 px-4"><Badge variant={r.isActive ? 'success' : 'danger'}>{r.isActive ? 'Active' : 'Inactive'}</Badge></td>
                    <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums">{new Date(r.createdDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })}</td>
                    <td className="py-3 px-4" onClick={e => e.stopPropagation()}>
                      <button onClick={() => openRoleEdit(r)} className="p-1.5 rounded-md hover:bg-accent/10 text-muted-foreground hover:text-foreground transition-colors cursor-pointer"><Edit2 className="h-3.5 w-3.5" /></button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            {rolesList.length} roles configured
          </div>
        </Card>
      )}

      {/* Create User Modal */}
      <Modal open={createUser} onClose={() => setCreateUser(false)} title="Create User" subtitle="Add a new user account"
        footer={<><Button variant="outline" size="sm" onClick={() => setCreateUser(false)}>Cancel</Button><Button size="sm" disabled={!createUserForm.username || !createUserForm.password || createUserForm.password.length < 8} onClick={async () => {
          try {
            await api.post('/users', { username: createUserForm.username, password: createUserForm.password, email: createUserForm.email, fullName: createUserForm.fullName, roleId: createUserForm.roleId ? Number(createUserForm.roleId) : undefined })
            toast.success('User created successfully')
            setCreateUser(false)
            reloadUsers()
          } catch { toast.error('Failed to create user') }
        }}>Create User</Button></>}>
        <div className="grid grid-cols-2 gap-3">
          <div><Label required>Username</Label><Input value={createUserForm.username} onChange={e => setCreateUserForm(p => ({ ...p, username: e.target.value }))} placeholder="user@ali-sons.com" /></div>
          <div><Label required>Password</Label><Input type="password" value={createUserForm.password} onChange={e => setCreateUserForm(p => ({ ...p, password: e.target.value }))} placeholder="Min 6 characters" /></div>
        </div>
        {createUserForm.password.length > 0 && createUserForm.password.length < 8 && <p className="text-[11px] text-destructive">Min 8 characters, uppercase, lowercase, number, special character</p>}
        <div className="grid grid-cols-2 gap-3">
          <div><Label>Full Name</Label><Input value={createUserForm.fullName} onChange={e => setCreateUserForm(p => ({ ...p, fullName: e.target.value }))} placeholder="Full name" /></div>
          <div><Label>Email</Label><Input value={createUserForm.email} onChange={e => setCreateUserForm(p => ({ ...p, email: e.target.value }))} placeholder="Email" type="email" /></div>
        </div>
        <div><Label required>Role</Label><Select value={createUserForm.roleId} onChange={e => setCreateUserForm(p => ({ ...p, roleId: e.target.value }))} placeholder="Select role" options={activeRoles} /></div>
      </Modal>

      {/* Edit User Modal */}
      <Modal open={!!editUser} onClose={() => setEditUser(null)} title="Edit User" subtitle={editUser?.email}
        footer={<><Button variant="outline" size="sm" onClick={() => setEditUser(null)}>Cancel</Button><Button size="sm" onClick={saveEditUser}>Save Changes</Button></>}>
        {editUser && <>
          <div><Label>Username</Label><Input value={editUser.username} disabled className="bg-muted/30 cursor-not-allowed" /></div>
          <div className="grid grid-cols-2 gap-3">
            <div><Label>Full Name</Label><Input value={editUserForm.fullName} onChange={e => setEditUserForm(p => ({ ...p, fullName: e.target.value }))} /></div>
            <div><Label>Email</Label><Input value={editUserForm.email} onChange={e => setEditUserForm(p => ({ ...p, email: e.target.value }))} type="email" /></div>
          </div>
          <div><Label required>Role</Label><Select value={editUserForm.roleId} onChange={e => setEditUserForm(p => ({ ...p, roleId: e.target.value }))} options={activeRoles} /></div>
          <div className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
            <div><p className="text-[12px] font-medium text-foreground">Active</p><p className="text-[10px] text-muted-foreground">Allow sign in</p></div>
            <button onClick={() => setEditUserForm(p => ({ ...p, isActive: !p.isActive }))} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', editUserForm.isActive ? 'bg-success' : 'bg-muted-foreground/30')}>
              <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', editUserForm.isActive ? 'translate-x-4' : 'translate-x-0.5')} />
            </button>
          </div>
        </>}
      </Modal>

      {/* Edit Role Modal */}
      <Modal open={!!editRole} onClose={() => setEditRole(null)} title="Edit Role" subtitle={editRole?.roleName} wide
        footer={<><Button variant="outline" size="sm" onClick={() => setEditRole(null)}>Cancel</Button><Button size="sm" onClick={saveRole}>Save Changes</Button></>}>
        <div><Label required>Role Name</Label><Input value={roleForm.roleName} onChange={e => setRoleForm(p => ({ ...p, roleName: e.target.value }))} /></div>
        <div><Label>Description</Label><Input value={roleForm.description} onChange={e => setRoleForm(p => ({ ...p, description: e.target.value }))} /></div>
        <div><Label>Ticket Scope</Label><Select value={roleForm.ticketScope} onChange={e => setRoleForm(p => ({ ...p, ticketScope: e.target.value }))} options={[{ value: 'all', label: 'All Tickets' }, { value: 'own', label: 'Own Tickets Only' }, { value: 'assigned', label: 'Assigned Only' }]} /></div>
        <div className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
          <div><p className="text-[12px] font-medium text-foreground">Active</p><p className="text-[10px] text-muted-foreground">Enable this role</p></div>
          <button onClick={() => setRoleForm(p => ({ ...p, isActive: !p.isActive }))} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', roleForm.isActive ? 'bg-success' : 'bg-muted-foreground/30')}>
            <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', roleForm.isActive ? 'translate-x-4' : 'translate-x-0.5')} />
          </button>
        </div>
        {renderPermissionsSection(isAdminRole(editRole?.roleId))}
      </Modal>

      {/* Create Role Modal */}
      <Modal open={createRole} onClose={() => setCreateRole(false)} title="Create Role" subtitle="Define role name, permissions, and ticket visibility" wide
        footer={<><Button variant="outline" size="sm" onClick={() => setCreateRole(false)}>Cancel</Button><Button size="sm" disabled={!roleForm.roleName} onClick={saveRole}>Create Role</Button></>}>
        <div><Label required>Role Name</Label><Input value={roleForm.roleName} onChange={e => setRoleForm(p => ({ ...p, roleName: e.target.value }))} placeholder="Enter role name" /></div>
        <div>
          <Label>Description</Label>
          <textarea value={roleForm.description} onChange={e => setRoleForm(p => ({ ...p, description: e.target.value }))} placeholder="Enter description"
            className="flex w-full rounded-lg border border-input bg-card px-3.5 py-2.5 text-sm transition-all duration-200 placeholder:text-muted-foreground/50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gold/20 focus-visible:border-gold resize-none h-20" />
        </div>
        <div className="border-t pt-4" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Label required>Ticket Visibility</Label>
          <div className="space-y-3 mt-2">
            {[
              { value: 'all', label: 'All Tickets', desc: 'Can view all tickets in the system' },
              { value: 'own', label: 'Own Created Only', desc: 'Can only view tickets they created' },
              { value: 'assigned', label: 'Assigned Only', desc: 'Can only view tickets assigned to them' },
            ].map(opt => (
              <label key={opt.value} className="flex items-start gap-3 cursor-pointer">
                <input type="radio" name="ticketScope" value={opt.value} checked={roleForm.ticketScope === opt.value}
                  onChange={e => setRoleForm(p => ({ ...p, ticketScope: e.target.value }))}
                  className="mt-0.5 h-4 w-4 accent-info cursor-pointer" />
                <div>
                  <span className="text-[13px] font-medium text-foreground">{opt.label}</span>
                  <span className="text-[11px] text-muted-foreground block">{opt.desc}</span>
                </div>
              </label>
            ))}
          </div>
        </div>
        {renderPermissionsSection(false)}
      </Modal>
    </div>
  )
}
