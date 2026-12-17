"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminNotification, AdminUser, UserAccount, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { DataTable } from "../ui/DataTable";
import { Modal } from "../ui/Modal";
import { PlusIcon, XIcon } from "../ui/Icons";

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
    <DataTable
      title="Historique des notifications"
      rows={shown}
      totalCount={notifications.length}
      getRowId={(notification) => notification.id}
      loading={loading}
      loadingLabel="Chargement des notifications…"
      emptyLabel={notifications.length ? "Aucune notification ne correspond à cette recherche." : "Aucune notification n’a encore été créée."}
      searchQuery={query}
      onSearchChange={setQuery}
      searchPlaceholder="Titre, contenu ou e-mail…"
      searchAriaLabel="Rechercher une notification"
      exportFilename="tvchap-notifications.csv"
      columns={[
        {
          key: "message",
          header: "MESSAGE",
          sortValue: (n) => n.title,
          exportValue: (n) => `${n.title} — ${n.body}`,
          render: (notification) => (
            <span className="user-cell"><strong>{notification.title}</strong><small>{notification.body}</small></span>
          ),
        },
        {
          key: "kind",
          header: "TYPE",
          sortValue: (n) => n.kind,
          render: (notification) => <span className="badge badge-muted">{notification.kind}</span>,
        },
        {
          key: "recipient",
          header: "DESTINATAIRE",
          sortValue: (n) => n.recipient_email,
          render: (notification) => notification.recipient_email,
        },
        {
          key: "date",
          header: "DATE",
          align: "right",
          sortValue: (n) => new Date(n.created_at).getTime(),
          exportValue: (n) => new Date(n.created_at).toLocaleDateString("fr-FR"),
          render: (notification) => new Date(notification.created_at).toLocaleDateString("fr-FR"),
        },
      ]}
    />
  </AdminShell>;
}
