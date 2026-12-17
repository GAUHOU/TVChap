"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminRole, AdminUser, PlaybackSettings, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";

const roleLabels: Record<string, string> = { user: "Utilisateur", admin: "Administrateur", superadmin: "Super administrateur" };

export default function RolesPage() {
  const router = useRouter();
  const [user, setUser] = useState<AdminUser | null>(null);
  const [roles, setRoles] = useState<AdminRole[]>([]);
  const [duration, setDuration] = useState("300");
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) { router.replace("/"); return; }
    Promise.all([api<AdminRole[]>("/admin/roles"), api<PlaybackSettings>("/admin/settings/playback")])
      .then(([roleData, settings]) => { setRoles(roleData); setDuration(String(settings.trial_duration_seconds)); })
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  async function saveSettings(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(""); setSuccess(""); setSaving(true);
    try {
      const saved = await api<PlaybackSettings>("/admin/settings/playback", { method: "PATCH", body: JSON.stringify({ trial_duration_seconds: Number(duration) }) });
      setDuration(String(saved.trial_duration_seconds)); setSuccess("Les paramètres de lecture ont été enregistrés.");
      showActionFeedback("success", "Les paramètres de lecture ont été enregistrés.");
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Enregistrement impossible.";
      setError(message); showActionFeedback("error", message);
    }
    finally { setSaving(false); }
  }

  const isSuperadmin = user?.role?.toLowerCase() === "superadmin";

  return <AdminShell active="roles" user={user}>
    <div className="page-heading"><div><span className="eyebrow muted">CONFIGURATION</span><h1>Paramètres &amp; rôles</h1><p>Consultez les droits attribués aux rôles et configurez la lecture.</p></div></div>
    {error && <div className="notice error-notice">{error}</div>}{success && <div className="notice success-notice">{success}</div>}
    {!isSuperadmin && user && <div className="notice info-notice">Les réglages sont consultables avec votre rôle. Leur modification est réservée aux super administrateurs.</div>}
    <div className="settings-grid">
      <section className="card settings-card"><div className="card-heading"><div><span className="eyebrow muted">LECTURE VIDÉO</span><h2>Durée de l’essai gratuit</h2></div></div>
        {loading ? <div className="empty-state">Chargement des paramètres…</div> : <form className="settings-form" onSubmit={saveSettings}><label>Durée en secondes<input type="number" required min={30} max={3600} step={30} value={duration} disabled={!isSuperadmin} onChange={(event) => setDuration(event.target.value)} /></label><p className="form-hint">Cette durée est appliquée aux sessions de visionnage sans abonnement. Valeur autorisée : 30 à 3 600 secondes.</p>{isSuperadmin && <button className="primary-button" disabled={saving}>{saving ? "Enregistrement…" : "Enregistrer les paramètres"}</button>}</form>}
      </section>
      <section className="card settings-card role-info-card"><div className="card-heading"><div><span className="eyebrow muted">ACCÈS ADMINISTRATEUR</span><h2>Gestion des rôles</h2></div></div><p>Les rôles et permissions ci-dessous sont définis par le backend. L’attribution des rôles aux comptes se fait dans la page Utilisateurs.</p><a href="/users" className="text-link">Gérer les comptes <span aria-hidden="true">→</span></a></section>
    </div>
    <section className="role-grid">{roles.map((role) => <article className="card role-card" key={role.name}><div className="role-card-heading"><span className="role-badge">{roleLabels[role.name] ?? role.name}</span><strong>{role.permissions.length} permissions</strong></div>{role.permissions.length ? <ul>{role.permissions.map((permission) => <li key={permission.key}><code>{permission.key}</code><span>{permission.description}</span></li>)}</ul> : <div className="empty-role">Aucune permission administrative.</div>}</article>)}</section>
    <p className="settings-footnote">{!loading && roles.length === 0 ? "Aucun rôle n’a été retourné par le backend." : "Les droits affichés sont définis côté serveur; leur modification nécessite une évolution des règles d’autorisation du backend."}</p>
  </AdminShell>;
}
