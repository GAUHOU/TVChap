"use client";

import { useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminUser, UserAccount, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { DataTable } from "../ui/DataTable";

const roleLabels: Record<string, string> = { user: "Utilisateur", admin: "Administrateur", superadmin: "Super administrateur" };

export default function UsersPage() {
  const router = useRouter();
  const [users, setUsers] = useState<UserAccount[]>([]);
  const [user, setUser] = useState<AdminUser | null>(null);
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [savingId, setSavingId] = useState("");

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) { router.replace("/"); return; }
    api<UserAccount[]>("/admin/users")
      .then(setUsers)
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  async function updateUser(id: string, changes: { role?: string; is_active?: boolean }) {
    setError(""); setSavingId(id);
    try {
      const updated = changes.role
        ? await api<{ user_id: string; role: string }>(`/admin/users/${id}/role`, { method: "PATCH", body: JSON.stringify({ role: changes.role }) }).then((result) => ({ role: result.role }))
        : await api<UserAccount>(`/admin/users/${id}/status`, { method: "PATCH", body: JSON.stringify({ is_active: changes.is_active }) }).then((result) => ({ role: result.role, is_active: result.is_active }));
      setUsers((current) => current.map((item) => item.id === id ? { ...item, ...updated } : item));
      showActionFeedback("success", changes.role ? "Le rôle de l’utilisateur a été modifié." : `Le compte a été ${changes.is_active ? "réactivé" : "suspendu"}.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Mise à jour impossible.";
      setError(message); showActionFeedback("error", message);
    }
    finally { setSavingId(""); }
  }

  const isSuperadmin = user?.role?.toLowerCase() === "superadmin";
  const shown = useMemo(() => users.filter((account) => `${account.display_name ?? ""} ${account.email} ${account.phone_number ?? ""} ${account.role}`.toLowerCase().includes(query.toLowerCase())), [users, query]);

  return <AdminShell active="users" user={user}>
    <div className="page-heading"><div><span className="eyebrow muted">COMPTES ET ACCÈS</span><h1>Utilisateurs</h1><p>Consultez les comptes et gérez leurs droits d’accès.</p></div><div className="date-chip">{users.length} comptes chargés</div></div>
    {error && <div className="notice error-notice">{error}</div>}
    {!isSuperadmin && user && <div className="notice info-notice">Votre rôle permet la consultation. Seul un super administrateur peut modifier les rôles et l’accès aux comptes.</div>}
    <DataTable
      title="Comptes utilisateurs"
      rows={shown}
      totalCount={users.length}
      getRowId={(account) => account.id}
      loading={loading}
      loadingLabel="Chargement des utilisateurs…"
      emptyLabel={users.length ? "Aucun compte ne correspond à cette recherche." : "Aucun utilisateur enregistré."}
      searchQuery={query}
      onSearchChange={setQuery}
      searchPlaceholder="Nom, e-mail ou téléphone…"
      searchAriaLabel="Rechercher un utilisateur"
      exportFilename="tvchap-utilisateurs.csv"
      columns={[
        {
          key: "user",
          header: "UTILISATEUR",
          sortValue: (a) => a.display_name || a.email,
          exportValue: (a) => `${a.display_name || "Sans nom"} (${a.email})`,
          render: (account) => (
            <>
              <span className="channel-avatar">{(account.display_name || account.email).slice(0, 1).toUpperCase()}</span>
              <span className="user-cell"><strong>{account.display_name || "Sans nom"}</strong><small>{account.email}</small></span>
            </>
          ),
        },
        {
          key: "phone",
          header: "TÉLÉPHONE",
          sortValue: (a) => a.phone_number ?? "",
          render: (account) => account.phone_number || "—",
        },
        {
          key: "role",
          header: "RÔLE",
          sortValue: (a) => roleLabels[a.role] ?? a.role,
          render: (account) => isSuperadmin ? (
            <select className="table-select" aria-label={`Rôle de ${account.email}`} value={account.role} disabled={savingId === account.id || account.id === user?.id} onChange={(event) => updateUser(account.id, { role: event.target.value })}>
              <option value="user">Utilisateur</option>
              <option value="admin">Administrateur</option>
              <option value="superadmin">Super administrateur</option>
            </select>
          ) : (
            <span className="badge badge-muted">{roleLabels[account.role] ?? account.role}</span>
          ),
        },
        {
          key: "status",
          header: "STATUT",
          sortValue: (a) => (a.is_active ? "Actif" : "Suspendu"),
          render: (account) => isSuperadmin ? (
            <button type="button" className={`table-action ${account.is_active ? "deactivate" : "activate"}`} disabled={savingId === account.id || account.id === user?.id} onClick={() => updateUser(account.id, { is_active: !account.is_active })}>
              {savingId === account.id ? "…" : account.is_active ? "Actif · Suspendre" : "Suspendu · Réactiver"}
            </button>
          ) : (
            <span className={`badge ${account.is_active ? "badge-free" : "badge-muted"}`}>{account.is_active ? "Actif" : "Suspendu"}</span>
          ),
        },
        {
          key: "created_at",
          header: "INSCRIPTION",
          align: "right",
          sortValue: (a) => new Date(a.created_at).getTime(),
          exportValue: (a) => new Date(a.created_at).toLocaleDateString("fr-FR"),
          render: (account) => new Date(account.created_at).toLocaleDateString("fr-FR"),
        },
      ]}
    />
  </AdminShell>;
}
