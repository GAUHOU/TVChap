"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminNotification, AdminUser, UserAccount, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { Modal } from "../ui/Modal";
import { PlusIcon, SearchIcon, XIcon } from "../ui/Icons";

export default function NotificationsPage() {
  const router = useRouter();
  const [notifications, setNotifications] = useState<AdminNotification[]>([]);
  const [recipients, setRecipients] = useState<UserAccount[]>([]);
  const [user, setUser] = useState<AdminUser | null>(null);
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [loading, setLoading] = useState(true);
  const [creating, setCreating] = useState(false);
  const [saving, setSaving] = useState(false);
  const [kind, setKind] = useState("platform_news");
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [recipientUserId, setRecipientUserId] = useState("");

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) { router.replace("/"); return; }
    Promise.all([api<AdminNotification[]>("/admin/notifications"), api<UserAccount[]>("/admin/users")])
      .then(([items, accounts]) => { setNotifications(items); setRecipients(accounts.filter((account) => account.is_active)); })
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  async function sendNotification(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(""); setSuccess(""); setSaving(true);
    try {
      const result = await api<{ recipients_count: number; sent_at: string }>("/admin/notifications", {
        method: "POST",
        body: JSON.stringify({ kind, title: title.trim(), body: body.trim(), recipient_user_id: recipientUserId || null }),
      });
      setSuccess(`Notification créée pour ${result.recipients_count} compte${result.recipients_count > 1 ? "s" : ""}.`);
      showActionFeedback("success", `Notification créée pour ${result.recipients_count} compte${result.recipients_count > 1 ? "s" : ""}.`);
      setCreating(false); setTitle(""); setBody(""); setRecipientUserId("");
      const latest = await api<AdminNotification[]>("/admin/notifications");
      setNotifications(latest);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Envoi impossible.";
      setError(message); showActionFeedback("error", message);
    }
    finally { setSaving(false); }
  }

  const shown = useMemo(() => notifications.filter((notification) => `${notification.title} ${notification.body} ${notification.recipient_email} ${notification.kind}`.toLowerCase().includes(query.toLowerCase())), [notifications, query]);

  return <AdminShell active="notifications" user={user}>
    <div className="page-heading"><div><span className="eyebrow muted">COMMUNICATION</span><h1>Notifications</h1><p>Créez des notifications visibles dans les comptes TVChap.</p></div><button className="primary-button" onClick={() => { setError(""); setSuccess(""); setCreating(true); }}><PlusIcon size={16} /> Nouvelle notification</button></div>
    {error && <div className="notice error-notice">{error}</div>}{success && <div className="notice success-notice">{success}</div>}
    <div className="notice info-notice">Les notifications sont ajoutées au centre de notifications de l’application. L’envoi par e-mail ou par notification push n’est pas configuré dans le backend.</div>
    {creating && <Modal label="Nouvelle notification" onClose={() => setCreating(false)}><section className="card create-card">
      <div className="create-heading"><div><span className="eyebrow muted">MESSAGE AUX UTILISATEURS</span><h2>Nouvelle notification</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => setCreating(false)}><XIcon size={18} /></button></div>
      <form id="notification-create-form" className="create-form" onSubmit={sendNotification}>
        <label>Type<select value={kind} onChange={(event) => setKind(event.target.value)}><option value="platform_news">Actualité TVChap</option><option value="new_channel">Nouvelle chaîne</option><option value="subscription_update">Abonnement</option><option value="payment_update">Paiement</option></select></label>
        <label className="form-full-field">Destinataires<select value={recipientUserId} onChange={(event) => setRecipientUserId(event.target.value)}><option value="">Tous les comptes actifs</option>{recipients.map((recipient) => <option key={recipient.id} value={recipient.id}>{recipient.display_name || recipient.email} · {recipient.email}</option>)}</select></label>
        <label className="form-full-field">Titre<input required minLength={2} maxLength={160} value={title} onChange={(event) => setTitle(event.target.value)} placeholder="Titre du message" /></label>
        <label className="form-full-field">Message<textarea required minLength={2} maxLength={1000} rows={4} value={body} onChange={(event) => setBody(event.target.value)} placeholder="Contenu de la notification" /></label>
        <p className="form-hint">Le message sera enregistré dans le centre de notifications des comptes actifs.</p>
      </form>
      <div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => setCreating(false)}>Annuler</button><button form="notification-create-form" type="submit" className="primary-button" disabled={saving}>{saving ? "Envoi…" : "Créer la notification"}</button></div>
    </section></Modal>}
    <section className="card full-table-card"><div className="list-toolbar"><div><h2>Historique des notifications</h2><span className="muted-text">{loading ? "Chargement…" : `${shown.length} résultat${shown.length > 1 ? "s" : ""}`}</span></div><label className="search-box"><SearchIcon size={15} /><input aria-label="Rechercher une notification" placeholder="Titre, contenu ou e-mail…" value={query} onChange={(event) => setQuery(event.target.value)} /></label></div>
      {loading ? <div className="empty-state">Chargement des notifications…</div> : shown.length === 0 ? <div className="empty-state">{notifications.length ? "Aucune notification ne correspond à cette recherche." : "Aucune notification n’a encore été créée."}</div> : <div className="table-wrap"><table><thead><tr><th>MESSAGE</th><th>TYPE</th><th>DESTINATAIRE</th><th>DATE</th></tr></thead><tbody>{shown.map((notification) => <tr key={notification.id}><td><span className="user-cell"><strong>{notification.title}</strong><small>{notification.body}</small></span></td><td><span className="badge badge-muted">{notification.kind}</span></td><td>{notification.recipient_email}</td><td>{new Date(notification.created_at).toLocaleDateString("fr-FR")}</td></tr>)}</tbody></table></div>}
    </section>
  </AdminShell>;
}
