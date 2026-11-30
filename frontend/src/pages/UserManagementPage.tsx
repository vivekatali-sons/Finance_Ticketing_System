import { useState, useEffect } from 'react'
import { Search, Plus, Edit2, Shield, Users, X, Info, ChevronLeft, ChevronRight, Globe, Trash2, Mail, Ban, ShieldCheck } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Avatar } from '@/components/ui/avatar'
import { Select } from '@/components/ui/select'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { Label } from '@/components/ui/label'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { api, apiUrl } from '@/services/api'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'

interface UserItem { userId: number; username: string; email: string; fullName: string; role: string; roleId: number; isActive: boolean; createdDate: string; lineManagerUserId?: number; lineManagerName?: string }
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
  const { user } = useAuth()
  const viewerIsAdmin = user?.role === 'Admin'
  const [users, setUsers] = useState<UserItem[]>([])
  const [rolesList, setRolesList] = useState<RoleItem[]>([])
  const [search, setSearch] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  const [roleFilter, setRoleFilter] = useState('')
  const [tab, setTab] = useState<'users' | 'roles' | 'domains' | 'intake'>('users')
  // Loading flags drive the shimmer skeletons so a slow fetch never looks like a
  // crashed/blank screen. Start true (an initial fetch is always in flight).
  const [usersLoading, setUsersLoading] = useState(true)
  const [rolesLoading, setRolesLoading] = useState(true)
  const [domainsLoading, setDomainsLoading] = useState(true)
  // Whitelisted email domains (auto-provision portal logins as User-level).
  const [domains, setDomains] = useState<{ domainId: number; domain: string; isActive: boolean }[]>([])
  const [newDomain, setNewDomain] = useState('')
  const reloadDomains = () => {
    setDomainsLoading(true)
    fetch(apiUrl('/whitelisted-domains'), { headers: { Authorization: `Bearer ${localStorage.getItem('token')}` } })
      .then(r => r.json()).then(res => setDomains(res.data || [])).catch(() => {}).finally(() => setDomainsLoading(false))
  }
  const addDomain = async () => {
    const d = newDomain.trim().replace(/^@/, '')
    if (!d) return
    try { await api.post('/whitelisted-domains', { domain: d }); setNewDomain(''); reloadDomains() }
    catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to add domain') }
  }
  const removeDomain = async (id: number) => {
    try { await api.post(`/whitelisted-domains/${id}/delete`, {}); reloadDomains() }
    catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to remove domain') }
  }
  useEffect(() => { if (tab === 'domains') reloadDomains() /* eslint-disable-next-line */ }, [tab])
  // Email Intake: DB-driven policy for who may create tickets by email (Unassigned queue).
  const [intakeLoading, setIntakeLoading] = useState(true)
  const [intakePolicy, setIntakePolicy] = useState<'all' | 'external' | 'internal'>('all')
  const [intakeInternalDomains, setIntakeInternalDomains] = useState('')
  const [intakeRules, setIntakeRules] = useState<{ id: number; ruleType: string; pattern: string; isActive: boolean; createdDate: string }[]>([])
  const [newBlock, setNewBlock] = useState('')
  const [newAllow, setNewAllow] = useState('')
  const reloadIntake = () => {
    setIntakeLoading(true)
    fetch(apiUrl('/email-intake'), { headers: { Authorization: `Bearer ${localStorage.getItem('token')}` } })
      .then(r => r.json()).then(res => {
        const d = res.data || {}
        setIntakePolicy((d.policy || 'all') as 'all' | 'external' | 'internal')
        setIntakeInternalDomains(d.internalDomains || '')
        setIntakeRules(d.rules || [])
      }).catch(() => {}).finally(() => setIntakeLoading(false))
  }
  const saveIntakeSettings = async () => {
    try { await api.post('/email-intake/settings', { policy: intakePolicy, internalDomains: intakeInternalDomains }); toast.success('Email policy saved') }
    catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to save') }
  }
  const addIntakeRule = async (ruleType: 'block' | 'allow', pattern: string, clear: () => void) => {
    const p = pattern.trim(); if (!p) return
    try { await api.post('/email-intake/rule', { ruleType, pattern: p }); clear(); reloadIntake() }
    catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to add rule') }
  }
  const deleteIntakeRule = async (id: number) => {
    try { await api.post(`/email-intake/rule/${id}/delete`, {}); reloadIntake() }
    catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to remove rule') }
  }
  useEffect(() => { if (tab === 'intake') reloadIntake() /* eslint-disable-next-line */ }, [tab])
  // Users: server-side pagination (page/size/total all driven by usp_User_List)
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(20)
  const [totalCount, setTotalCount] = useState(0)
  // Roles: client-side pagination (the roles list is small and fully loaded)
  const [rolePage, setRolePage] = useState(1)
  const ROLES_PER_PAGE = 20
  const isDark = useDarkMode()
  const toast = useToast()

  // User create
  const [createUser, setCreateUser] = useState(false)
  const [createUserForm, setCreateUserForm] = useState({ username: '', password: '', fullName: '', email: '', roleId: '', lineManagerUserId: '' })

  // User edit
  const [editUser, setEditUser] = useState<UserItem | null>(null)
  const [editUserForm, setEditUserForm] = useState({ fullName: '', email: '', roleId: '', isActive: true, lineManagerUserId: '' })

  // Active users as line-manager options (a user can't manage themselves).
  const managerOptions = (excludeUserId?: number) => users
    .filter(u => u.isActive && u.userId !== excludeUserId)
    .map(u => ({ value: u.userId, label: u.fullName || u.username, keywords: u.email }))

  // Role create/edit
  const [createRole, setCreateRole] = useState(false)
  const [editRole, setEditRole] = useState<RoleItem | null>(null)
  const [roleForm, setRoleForm] = useState({ roleName: '', description: '', ticketScope: 'all', isActive: true })

  // Permissions
  const [allPermissionGroups, setAllPermissionGroups] = useState<PermissionGroup[]>([])
  const [selectedPermissionIds, setSelectedPermissionIds] = useState<number[]>([])

  // Business-Unit scope. 'all' => unrestricted (no rows saved); 'specific' => restricted
  // to selectedBuIds. Non-BP roles default to 'all' (see all BUs).
  const [businessUnits, setBusinessUnits] = useState<{ id: number; name: string; code?: string }[]>([])
  const [buMode, setBuMode] = useState<'all' | 'specific'>('all')
  const [selectedBuIds, setSelectedBuIds] = useState<number[]>([])

  // Server-side: search + role filter + pagination all run in usp_User_List, so
  // the result set is the full DB match (not a client-side slice of the first N).
  const reloadUsers = () => {
    const p = new URLSearchParams()
    p.set('page', String(page))
    p.set('pageSize', String(pageSize))
    if (debouncedSearch) p.set('searchTerm', debouncedSearch)
    if (roleFilter) p.set('role', roleFilter)
    setUsersLoading(true)
    api.get<any>(`/users?${p.toString()}`)
      .then(res => {
        if (res.data?.items) { setUsers(res.data.items); setTotalCount(res.data.totalCount ?? res.data.items.length) }
      })
      .catch(() => {})
      .finally(() => setUsersLoading(false))
  }

  const reloadRoles = () => {
    setRolesLoading(true)
    api.get<any>('/roles')
      .then(res => {
        if (res.data) setRolesList(res.data.map((r: any) => ({ roleId: r.roleId, roleName: r.roleName, description: r.description, ticketScope: r.ticketScope, isActive: r.isActive, createdDate: r.createdDate })))
      })
      .catch(() => {})
      .finally(() => setRolesLoading(false))
  }

  // Debounce the search box; reset to page 1 on a new query.
  useEffect(() => {
    const id = setTimeout(() => { setDebouncedSearch(search); setPage(1) }, 300)
    return () => clearTimeout(id)
  }, [search])

  // Re-fetch users whenever page / size / search / role changes (all server-side).
  useEffect(() => { reloadUsers() // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [page, pageSize, debouncedSearch, roleFilter])

  useEffect(() => {
    reloadRoles()
  }, [])

  // Business Units feed the per-role BU multi-select (Business Partner scoping).
  useEffect(() => {
    api.get<any>('/lookup/business-units')
      .then(res => {
        const list = res.data || res
        if (Array.isArray(list)) setBusinessUnits(list.filter((b: any) => b.isActive !== false).map((b: any) => ({ id: Number(b.id), name: b.name, code: b.description })))
      })
      .catch(() => {})
  }, [])

  // The permission catalog only feeds the Create/Edit Role modals (closed by
  // default), so load it lazily the first time a role modal opens. One-shot
  // guard keeps it to a single fetch for the page lifetime.
  const [permissionsLoaded, setPermissionsLoaded] = useState(false)
  const ensurePermissionsLoaded = () => {
    if (permissionsLoaded) return
    setPermissionsLoaded(true)
    api.get<any>('/roles/permissions')
      .then(res => { const list = res.data || res; if (Array.isArray(list)) setAllPermissionGroups(list) })
      .catch(() => { setPermissionsLoaded(false) })
  }

  const activeRoles = rolesList.filter(r => r.isActive).map(r => ({ value: r.roleId, label: r.roleName }))

  // User-tab role filter chips. All per-BU "Business Partner (BUCode)" roles collapse
  // into ONE "Business Partner" chip (else 19 chips flood the bar). Selecting it sends
  // role="Business Partner", which usp_User_List matches to every Business Partner (%) role.
  const userRoleChips = (() => {
    const out: string[] = []
    let bpAdded = false
    for (const r of rolesList) {
      if (!r.isActive) continue
      if (!viewerIsAdmin && r.roleName === 'Admin') continue // Admins are ghost users to non-admins
      // Mirror the backend's LIKE 'Business Partner (%' EXACTLY so a future distinct role
      // like "Business Partner Manager" stays its own chip and remains filterable.
      if (/^Business Partner \(/.test(r.roleName)) { if (!bpAdded) { out.push('Business Partner'); bpAdded = true } }
      else out.push(r.roleName)
    }
    return ['All', ...out]
  })()

  const totalPages = Math.ceil(totalCount / pageSize) || 1
  const roleTotalPages = Math.ceil(rolesList.length / ROLES_PER_PAGE) || 1
  const pagedRoles = rolesList.slice((rolePage - 1) * ROLES_PER_PAGE, rolePage * ROLES_PER_PAGE)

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
    setEditUserForm({ fullName: u.fullName, email: u.email, roleId: String(u.roleId), isActive: u.isActive, lineManagerUserId: u.lineManagerUserId ? String(u.lineManagerUserId) : '' })
    setEditUser(u)
  }

  // Save edit user
  const saveEditUser = async () => {
    if (!editUser) return
    try {
      await api.post(`/users/${editUser.userId}`, { email: editUserForm.email, fullName: editUserForm.fullName, roleId: Number(editUserForm.roleId), isActive: editUserForm.isActive, lineManagerUserId: editUserForm.lineManagerUserId ? Number(editUserForm.lineManagerUserId) : null })
      toast.success('User updated successfully')
      setEditUser(null)
      reloadUsers()
    } catch { toast.error('Failed to update user') }
  }

  // Role edit/create helpers
  const openRoleEdit = async (role: RoleItem) => {
    ensurePermissionsLoaded()
    setRoleForm({ roleName: role.roleName, description: role.description, ticketScope: role.ticketScope, isActive: role.isActive })
    setEditRole(role)
    // Load current role permissions + BU scope
    setSelectedPermissionIds([]); setSelectedBuIds([]); setBuMode('all')
    try {
      const token = localStorage.getItem('token')
      const res = await fetch(apiUrl(`/roles/${role.roleId}`), { headers: { Authorization: `Bearer ${token}` } }).then(r => r.json())
      const detail = res.data || res
      if (detail.permissionIds && Array.isArray(detail.permissionIds)) setSelectedPermissionIds(detail.permissionIds)
      const buIds = Array.isArray(detail.businessUnitIds) ? detail.businessUnitIds.map((x: any) => Number(x)) : []
      setSelectedBuIds(buIds)
      setBuMode(buIds.length ? 'specific' : 'all')
    } catch { /* keep defaults */ }
  }

  const openRoleCreate = () => {
    ensurePermissionsLoaded()
    setRoleForm({ roleName: '', description: '', ticketScope: 'all', isActive: true })
    setSelectedPermissionIds([])
    setSelectedBuIds([]); setBuMode('all')
    setCreateRole(true)
  }

  const saveRole = async () => {
    // 'all' => send [] (unrestricted, no RoleBusinessUnit rows). 'specific' => the picked BUs.
    const businessUnitIds = buMode === 'specific' ? selectedBuIds : []
    if (buMode === 'specific' && businessUnitIds.length === 0) { toast.error('Select at least one Business Unit, or choose "All Business Units"'); return }
    try {
      if (editRole) {
        await api.post(`/roles/${editRole.roleId}`, { roleName: roleForm.roleName, description: roleForm.description, ticketScope: roleForm.ticketScope, isActive: roleForm.isActive, permissionIds: selectedPermissionIds, businessUnitIds })
        toast.success('Role updated successfully')
        setEditRole(null)
      } else {
        await api.post('/roles', { roleName: roleForm.roleName, description: roleForm.description, ticketScope: roleForm.ticketScope, permissionIds: selectedPermissionIds, businessUnitIds })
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

  // Shimmer skeleton rows for table loading states. `widths` sets each cell's bar
  // width (%) so the placeholder mirrors the real column shapes.
  const SkeletonRows = ({ rows, widths, avatarFirstCol = false }: { rows: number; widths: number[]; avatarFirstCol?: boolean }) => (
    <>
      {Array.from({ length: rows }).map((_, i) => (
        <tr key={`sk-${i}`} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
          {widths.map((w, j) => (
            <td key={j} className="py-3.5 px-4 first:pl-5">
              {avatarFirstCol && j === 1 ? (
                <div className="flex items-center gap-3">
                  <div className="h-8 w-8 rounded-full bg-muted-foreground/10 animate-pulse shrink-0" />
                  <div className="flex-1 space-y-1.5">
                    <div className="h-3 rounded bg-muted-foreground/10 animate-pulse" style={{ width: '55%' }} />
                    <div className="h-2.5 rounded bg-muted-foreground/[0.07] animate-pulse" style={{ width: '75%' }} />
                  </div>
                </div>
              ) : (
                <div className="h-3.5 rounded bg-muted-foreground/10 animate-pulse" style={{ width: `${w}%` }} />
              )}
            </td>
          ))}
        </tr>
      ))}
    </>
  )

  const EmptyRow = ({ colSpan, text }: { colSpan: number; text: string }) => (
    <tr><td colSpan={colSpan} className="py-12 text-center text-[13px] text-muted-foreground">{text}</td></tr>
  )

  const toggleBu = (id: number) => setSelectedBuIds(prev => prev.includes(id) ? prev.filter(x => x !== id) : [...prev, id])

  const renderBusinessUnitSection = (disabled: boolean) => (
    <div className="border-t pt-4 space-y-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
      <Label>Business Unit Access</Label>
      {disabled ? (
        <div className="flex items-center gap-2 rounded-lg p-2.5 text-[12px]" style={{ background: isDark ? 'rgba(59,130,246,0.08)' : '#EFF6FF', color: '#3B82F6' }}>
          <Info className="h-3.5 w-3.5 shrink-0" />
          Admin role always has access to all Business Units.
        </div>
      ) : (
        <>
          <div className="space-y-2">
            {[
              { value: 'all', label: 'All Business Units', desc: 'Can view tickets & reports across every BU (default)' },
              { value: 'specific', label: 'Specific Business Units', desc: 'Restrict to the selected BUs only (e.g. Business Partner)' },
            ].map(opt => (
              <label key={opt.value} className="flex items-start gap-3 cursor-pointer">
                <input type="radio" name="buMode" value={opt.value} checked={buMode === opt.value}
                  onChange={() => setBuMode(opt.value as 'all' | 'specific')} className="mt-0.5 h-4 w-4 accent-info cursor-pointer" />
                <div>
                  <span className="text-[13px] font-medium text-foreground">{opt.label}</span>
                  <span className="text-[11px] text-muted-foreground block">{opt.desc}</span>
                </div>
              </label>
            ))}
          </div>
          {buMode === 'specific' && (
            <div className="rounded-lg border p-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
              <div className="flex items-center justify-between mb-2">
                <span className="text-[11px] text-muted-foreground">{selectedBuIds.length} of {businessUnits.length} selected</span>
                <div className="flex gap-2">
                  <button type="button" className="text-[11px] text-info hover:underline" onClick={() => setSelectedBuIds(businessUnits.map(b => b.id))}>Select all</button>
                  <button type="button" className="text-[11px] text-muted-foreground hover:underline" onClick={() => setSelectedBuIds([])}>Clear</button>
                </div>
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-1.5 max-h-52 overflow-y-auto">
                {businessUnits.map(bu => (
                  <label key={bu.id} className="flex items-center gap-2 cursor-pointer">
                    <input type="checkbox" checked={selectedBuIds.includes(bu.id)} onChange={() => toggleBu(bu.id)} className="h-3.5 w-3.5 accent-info cursor-pointer" />
                    <span className="text-[12px] text-foreground">{bu.code ? `${bu.code} | ${bu.name}` : bu.name}</span>
                  </label>
                ))}
              </div>
            </div>
          )}
        </>
      )}
    </div>
  )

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
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      <div className="shrink-0 flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Users & Roles</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">{usersLoading && users.length === 0 ? '…' : (totalCount || users.length)} users &middot; {rolesLoading && rolesList.length === 0 ? '…' : rolesList.length} roles</p>
        </div>
        {tab === 'users' && <Button onClick={() => { setCreateUser(true); setCreateUserForm({ username: '', password: '', fullName: '', email: '', roleId: '', lineManagerUserId: '' }) }} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add User</Button>}
        {tab === 'roles' && <Button onClick={openRoleCreate} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add Role</Button>}
      </div>

      <div className="shrink-0 flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
        {[{ key: 'users' as const, label: 'Users', icon: Users }, { key: 'roles' as const, label: 'Roles & Permissions', icon: Shield }, { key: 'domains' as const, label: 'Whitelisted Domains', icon: Globe }, { key: 'intake' as const, label: 'Email Intake', icon: Mail }].map(t => (
          <button key={t.key} onClick={() => setTab(t.key)} className={cn('flex items-center gap-1.5 px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer', tab === t.key ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>
            <t.icon className="h-3.5 w-3.5" /> {t.label}
          </button>
        ))}
      </div>

      {/* USERS TAB */}
      {tab === 'users' && (
        <>
          <div className="shrink-0 flex items-center gap-3 flex-wrap">
            <div className="relative flex-1 min-w-[200px] max-w-[280px]">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
              <Input placeholder="Search users..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
            </div>
            <div className="flex items-center gap-1.5 flex-wrap">
              {userRoleChips.map(r => (
                <button key={r} onClick={() => { setRoleFilter(r === 'All' ? '' : r); setPage(1) }} className={cn('px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer', (r === 'All' ? !roleFilter : roleFilter === r) ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground')}>
                  {r}
                </button>
              ))}
            </div>
          </div>
          <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="flex-1 min-h-0 overflow-auto">
              <table className="w-full">
                <thead>
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['#', 'User', 'Role', 'Status', 'Joined', ''].map(col => (
                      <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {usersLoading && users.length === 0 ? (
                    <SkeletonRows rows={Math.min(pageSize, 8)} widths={[30, 0, 40, 30, 45, 20]} avatarFirstCol />
                  ) : users.length === 0 ? (
                    <EmptyRow colSpan={6} text={debouncedSearch || roleFilter ? 'No users match your filters.' : 'No users yet.'} />
                  ) : users.map((u, i) => (
                    <tr key={u.userId} className="transition-colors duration-100 hover:bg-accent/20"
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                      <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground tabular-nums">{(page - 1) * pageSize + i + 1}</td>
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
            <div className="shrink-0 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 px-4 sm:px-5 py-3" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              <span className="text-[12px] text-muted-foreground tabular-nums">
                {usersLoading && users.length === 0 ? '…' : <>{users.length} / {totalCount.toLocaleString()} user{totalCount !== 1 ? 's' : ''} {roleFilter && `(${roleFilter})`}</>}
              </span>
              <div className="flex items-center gap-3">
                <div className="flex items-center gap-1.5">
                  <span className="text-[11px] text-muted-foreground">Show</span>
                  <select value={pageSize} onChange={e => { setPageSize(Number(e.target.value)); setPage(1) }}
                    className="h-7 rounded border border-input bg-card px-1.5 text-[11px] text-foreground cursor-pointer focus:outline-none">
                    {[10, 20, 50, 100].map(n => <option key={n} value={n}>{n}</option>)}
                  </select>
                </div>
                <div className="flex items-center gap-1">
                  <button onClick={() => setPage(p => Math.max(1, p - 1))} disabled={page === 1}
                    className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer">
                    <ChevronLeft className="h-4 w-4" />
                  </button>
                  <span className="text-[12px] text-muted-foreground px-2 tabular-nums">{page} / {totalPages}</span>
                  <button onClick={() => setPage(p => Math.min(totalPages, p + 1))} disabled={page >= totalPages}
                    className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer">
                    <ChevronRight className="h-4 w-4" />
                  </button>
                </div>
              </div>
            </div>
          </Card>
        </>
      )}

      {/* ROLES TAB */}
      {tab === 'roles' && (
        <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="flex-1 min-h-0 overflow-auto">
            <table className="w-full">
              <thead className="sticky top-0 z-10 [&_th]:bg-card">
                <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                  {['#', 'Role Name', 'Description', 'Ticket Scope', 'Status', 'Created', ''].map(col => (
                    <th key={col || 'a'} className="text-left py-3 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {rolesLoading && rolesList.length === 0 ? (
                  <SkeletonRows rows={6} widths={[30, 45, 65, 40, 35, 45, 20]} />
                ) : pagedRoles.length === 0 ? (
                  <EmptyRow colSpan={7} text="No roles configured yet." />
                ) : pagedRoles.map((r, i) => (
                  <tr key={r.roleId} className="transition-colors duration-100 hover:bg-accent/20 cursor-pointer" onClick={() => openRoleEdit(r)}
                    style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                    <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground tabular-nums">{(rolePage - 1) * ROLES_PER_PAGE + i + 1}</td>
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
          <div className="shrink-0 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 px-4 sm:px-5 py-3" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            <span className="text-[12px] text-muted-foreground tabular-nums">{rolesLoading && rolesList.length === 0 ? 'Loading roles…' : `${rolesList.length} roles configured`}</span>
            {roleTotalPages > 1 && (
              <div className="flex items-center gap-1">
                <button onClick={() => setRolePage(p => Math.max(1, p - 1))} disabled={rolePage === 1}
                  className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer">
                  <ChevronLeft className="h-4 w-4" />
                </button>
                <span className="text-[12px] text-muted-foreground px-2 tabular-nums">{rolePage} / {roleTotalPages}</span>
                <button onClick={() => setRolePage(p => Math.min(roleTotalPages, p + 1))} disabled={rolePage >= roleTotalPages}
                  className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer">
                  <ChevronRight className="h-4 w-4" />
                </button>
              </div>
            )}
          </div>
        </Card>
      )}

      {/* WHITELISTED DOMAINS TAB */}
      {tab === 'domains' && (
        <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="shrink-0 p-4" style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            <div className="flex items-center gap-2 max-w-md">
              <Input placeholder="e.g. ali-sons.com" value={newDomain} onChange={e => setNewDomain(e.target.value)} onKeyDown={e => e.key === 'Enter' && addDomain()} className="h-9 text-[13px]" />
              <Button size="sm" onClick={addDomain} disabled={!newDomain.trim()} className="gap-1.5"><Plus className="h-3.5 w-3.5" /> Add</Button>
            </div>
            <p className="text-[11px] text-muted-foreground mt-2">Portal logins whose email domain is listed here are auto-created as <strong>User-level</strong> accounts (own tickets + create only).</p>
          </div>
          <div className="flex-1 min-h-0 overflow-auto">
            <table className="w-full">
              <thead className="sticky top-0 z-10 [&_th]:bg-card">
                <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                  {['#', 'Domain', 'Status', 'Added', ''].map(col => (
                    <th key={col || 'a'} className="text-left py-3 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {domainsLoading && domains.length === 0 && (
                  <SkeletonRows rows={4} widths={[30, 50, 30, 40, 20]} />
                )}
                {domains.map((d, i) => (
                  <tr key={d.domainId} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                    <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground/50 tabular-nums">{i + 1}</td>
                    <td className="py-3 px-4 text-[13px] font-medium text-foreground flex items-center gap-2"><Globe className="h-3.5 w-3.5 text-muted-foreground" /> @{d.domain}</td>
                    <td className="py-3 px-4"><span className={cn('text-[11px] px-2 py-0.5 rounded-full', d.isActive ? 'bg-emerald-100 text-emerald-700 dark:bg-emerald-950/40 dark:text-emerald-300' : 'bg-slate-100 text-slate-500')}>{d.isActive ? 'Active' : 'Inactive'}</span></td>
                    <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums">{d.domain && (d as any).createdDate ? new Date((d as any).createdDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : '-'}</td>
                    <td className="py-3 px-4"><button onClick={() => removeDomain(d.domainId)} className="p-1.5 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors cursor-pointer"><Trash2 className="h-3.5 w-3.5" /></button></td>
                  </tr>
                ))}
                {!domainsLoading && domains.length === 0 && (
                  <tr><td colSpan={5} className="py-12 text-center text-[13px] text-muted-foreground">No whitelisted domains yet.</td></tr>
                )}
              </tbody>
            </table>
          </div>
        </Card>
      )}

      {/* EMAIL INTAKE TAB */}
      {tab === 'intake' && (
        <div className="shrink-0 space-y-4">
          <Card className="p-4" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <h3 className="text-[13px] font-semibold text-foreground mb-1">Who can create tickets by email</h3>
            <p className="text-[11px] text-muted-foreground mb-3">Senders who aren't allowed to open a ticket get a "please use the FSS portal" reply instead. Replies to existing tickets always thread through.</p>
            <div className="flex flex-wrap gap-2 mb-4">
              {([['all', 'Everyone'], ['external', 'External only (block staff)'], ['internal', 'Internal only']] as const).map(([val, label]) => (
                <button key={val} onClick={() => setIntakePolicy(val)} className={cn('px-3 py-1.5 rounded-md text-[12px] font-medium border transition-all cursor-pointer', intakePolicy === val ? 'text-white' : 'bg-card text-muted-foreground border-border hover:text-foreground')} style={intakePolicy === val ? { background: '#0F2B5B', borderColor: '#0F2B5B' } : undefined}>{label}</button>
              ))}
            </div>
            <Label className="text-[11px]">Internal domains (comma-separated)</Label>
            <div className="flex items-center gap-2 mt-1 max-w-xl">
              <Input value={intakeInternalDomains} onChange={e => setIntakeInternalDomains(e.target.value)} placeholder="ali-sons.com, amwaj.ae" className="h-9 text-[13px]" />
              <Button size="sm" onClick={saveIntakeSettings}>Save</Button>
            </div>
          </Card>
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {(['block', 'allow'] as const).map(rt => {
              const isBlock = rt === 'block'
              const rules = intakeRules.filter(r => r.ruleType === rt)
              const val = isBlock ? newBlock : newAllow
              const setVal = isBlock ? setNewBlock : setNewAllow
              return (
                <Card key={rt} className="p-4" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
                  <h3 className="text-[13px] font-semibold text-foreground mb-1 flex items-center gap-2">
                    {isBlock ? <Ban className="h-4 w-4 text-red-500" /> : <ShieldCheck className="h-4 w-4 text-emerald-500" />}
                    {isBlock ? 'Blocked' : 'Allowed (exceptions)'}
                  </h3>
                  <p className="text-[11px] text-muted-foreground mb-3">{isBlock ? "These domains or addresses can't create tickets by email." : 'Always allowed to create by email, even if their domain is blocked.'}</p>
                  <div className="flex items-center gap-2 mb-3">
                    <Input value={val} onChange={e => setVal(e.target.value)} onKeyDown={e => e.key === 'Enter' && addIntakeRule(rt, val, () => setVal(''))} placeholder={isBlock ? 'spam-domain.com or someone@x.com' : 'vivek.k@ali-sons.com'} className="h-9 text-[13px]" />
                    <Button size="sm" onClick={() => addIntakeRule(rt, val, () => setVal(''))} disabled={!val.trim()} className="gap-1.5"><Plus className="h-3.5 w-3.5" /> Add</Button>
                  </div>
                  <div className="space-y-1">
                    {intakeLoading && rules.length === 0 && <p className="text-[12px] text-muted-foreground py-2">Loading…</p>}
                    {rules.map(r => (
                      <div key={r.id} className="flex items-center gap-2 px-2.5 py-2 rounded-md hover:bg-accent/40 text-[12px]">
                        {isBlock ? <Ban className="h-3.5 w-3.5 text-red-400 shrink-0" /> : <ShieldCheck className="h-3.5 w-3.5 text-emerald-400 shrink-0" />}
                        <span className="flex-1 truncate font-medium text-foreground">{r.pattern}</span>
                        <button onClick={() => deleteIntakeRule(r.id)} className="p-1 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors cursor-pointer"><Trash2 className="h-3.5 w-3.5" /></button>
                      </div>
                    ))}
                    {!intakeLoading && rules.length === 0 && <p className="text-[12px] text-muted-foreground py-3 text-center">None yet.</p>}
                  </div>
                </Card>
              )
            })}
          </div>
        </div>
      )}

      {/* Create User Modal */}
      <Modal open={createUser} onClose={() => setCreateUser(false)} title="Create User" subtitle="Add a new user account"
        footer={<><Button variant="outline" size="sm" onClick={() => setCreateUser(false)}>Cancel</Button><Button size="sm" disabled={!createUserForm.username || !createUserForm.password || createUserForm.password.length < 8} onClick={async () => {
          try {
            await api.post('/users', { username: createUserForm.username, password: createUserForm.password, email: createUserForm.email, fullName: createUserForm.fullName, roleId: createUserForm.roleId ? Number(createUserForm.roleId) : undefined, lineManagerUserId: createUserForm.lineManagerUserId ? Number(createUserForm.lineManagerUserId) : undefined })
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
        <div><Label>Line Manager <span className="font-normal text-muted-foreground">(notified on SLA escalation)</span></Label><SearchableSelect value={createUserForm.lineManagerUserId} onChange={v => setCreateUserForm(p => ({ ...p, lineManagerUserId: v }))} options={managerOptions()} placeholder="No line manager" /></div>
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
          <div><Label>Line Manager <span className="font-normal text-muted-foreground">(notified on SLA escalation)</span></Label><SearchableSelect value={editUserForm.lineManagerUserId} onChange={v => setEditUserForm(p => ({ ...p, lineManagerUserId: v }))} options={managerOptions(editUser.userId)} placeholder="No line manager" /></div>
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
        {renderBusinessUnitSection(isAdminRole(editRole?.roleId))}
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
        {renderBusinessUnitSection(false)}
        {renderPermissionsSection(false)}
      </Modal>
    </div>
  )
}
