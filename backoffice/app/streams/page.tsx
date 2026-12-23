"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminUser, api, Channel, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { DataTable } from "../ui/DataTable";
import { EditIcon, XIcon } from "../ui/Icons";
import { Modal } from "../ui/Modal";

type StreamFilter = "all" | "configured" | "missing" | "active" | "inactive";

export default function StreamsPage() {
  const router = useRouter();
  const [channels, setChannels] = useState<Channel[]>([]);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<StreamFilter>("all");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [user, setUser] = useState<AdminUser | null>(null);
  const [editing, setEditing] = useState<Channel | null>(null);
  const [streamUrl, setStreamUrl] = useState("");
  const [streamProtocol, setStreamProtocol] = useState<"hls" | "dash">("hls");
  const [saving, setSaving] = useState(false);

  async function loadChannels() {
    setError("");
    setLoading(true);
    try {
      const data = await api<Channel[]>("/admin/catalog/channels");
      setChannels(data);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Chargement des flux impossible.";
      setError(message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) {
      router.replace("/");
      return;
    }
    void loadChannels();
  }, [router]);

  function editStream(channel: Channel) {
    setError("");
    setEditing(channel);
    setStreamUrl(channel.stream_url ?? "");
    setStreamProtocol(channel.stream_protocol ?? "hls");
  }

  async function saveStream(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!editing) return;
    setSaving(true);
    setError("");
    try {
      const updated = await api<Channel>(`/admin/catalog/channels/${editing.id}`, {
        method: "PATCH",
        body: JSON.stringify({
          stream_url: streamUrl.trim(),
          stream_protocol: streamProtocol,
        }),
      });
      setChannels((current) => current.map((channel) => channel.id === updated.id ? updated : channel));
      showActionFeedback("success", `Le flux vidéo de « ${updated.name} » a été enregistré.`);
      setEditing(null);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Enregistrement du flux impossible.";
      setError(message);
      showActionFeedback("error", message);
    } finally {
      setSaving(false);
    }
  }

  const visibleChannels = useMemo(() => channels.filter((channel) => {
    const hasStream = Boolean(channel.stream_url?.trim());
    const text = `${channel.name} ${channel.country.name} ${channel.country.code} ${channel.stream_protocol ?? ""}`.toLowerCase();
    const matchesQuery = text.includes(query.trim().toLowerCase());
    const matchesFilter = filter === "all"
      || (filter === "configured" && hasStream)
      || (filter === "missing" && !hasStream)
      || (filter === "active" && channel.is_active)
      || (filter === "inactive" && !channel.is_active);
    return matchesQuery && matchesFilter;
  }), [channels, filter, query]);

  const configuredCount = channels.filter((channel) => Boolean(channel.stream_url?.trim())).length;
  const missingCount = channels.length - configuredCount;

  return <AdminShell active="streams" user={user}>
    <div className="page-heading">
      <div>
        <span className="eyebrow muted">DIFFUSION</span>
        <h1>Flux vidéo</h1>
        <p>Consultez et gérez les sources vidéo enregistrées pour les chaînes TV.</p>
      </div>
      <button type="button" className="secondary-button" disabled={loading} onClick={() => void loadChannels()}>
        Actualiser
      </button>
    </div>

    {error && !editing && <div className="notice error-notice">{error}</div>}

    <div className="stat-grid stream-stat-grid" aria-label="Résumé des flux vidéo">
      <article className="stat-card"><span>Chaînes du catalogue</span><strong>{loading ? "—" : channels.length}</strong><small>Données reçues du backend</small></article>
      <article className="stat-card"><span>Flux configurés</span><strong>{loading ? "—" : configuredCount}</strong><small>URL de diffusion enregistrée</small></article>
      <article className="stat-card"><span>Sans flux</span><strong>{loading ? "—" : missingCount}</strong><small>Chaînes nécessitant une source</small></article>
    </div>

    <DataTable
      title="Sources de diffusion"
      rows={visibleChannels}
      totalCount={channels.length}
      getRowId={(channel) => channel.id}
      loading={loading}
      loadingLabel="Chargement des flux depuis le backend…"
      emptyLabel={channels.length ? "Aucun flux ne correspond à ces filtres." : "Aucune chaîne reçue du backend."}
      searchQuery={query}
      onSearchChange={setQuery}
      searchPlaceholder="Rechercher une chaîne, un pays…"
      searchAriaLabel="Rechercher un flux vidéo"
      exportFilename="tvchap-flux-video.csv"
      filters={<div className="catalog-filters stream-filters" role="group" aria-label="Filtrer les flux vidéo">
        {([ ["all", "Tous"], ["configured", "Configurés"], ["missing", "Sans flux"], ["active", "Chaînes actives"], ["inactive", "Chaînes inactives"] ] as [StreamFilter, string][]).map(([value, label]) => (
          <button type="button" key={value} className={`filter-chip${filter === value ? " selected" : ""}`} aria-pressed={filter === value} onClick={() => setFilter(value)}>{label}</button>
        ))}
      </div>}
      columns={[
        {
          key: "channel",
          header: "CHAÎNE",
          sortValue: (channel) => channel.name,
          render: (channel) => <div className="stream-channel-cell">
            {channel.logo_url ? <img src={channel.logo_url} alt="" /> : <span className="channel-avatar">{channel.name.slice(0, 1).toUpperCase()}</span>}
            <span><strong>{channel.name}</strong><small>{channel.is_free ? "Gratuite" : "Payante"}</small></span>
          </div>,
        },
        {
          key: "country",
          header: "PAYS",
          sortValue: (channel) => channel.country.name,
          render: (channel) => <span><span className="country-code">{channel.country.code}</span>{channel.country.name}</span>,
        },
        {
          key: "protocol",
          header: "FORMAT",
          sortValue: (channel) => channel.stream_protocol ?? "",
          render: (channel) => channel.stream_protocol ? <span className="stream-protocol-badge">{channel.stream_protocol.toUpperCase()}</span> : "—",
        },
        {
          key: "url",
          header: "URL DE DIFFUSION",
          sortValue: (channel) => channel.stream_url ?? "",
          exportValue: (channel) => channel.stream_url ?? "",
          render: (channel) => channel.stream_url
            ? <a className="stream-url-link" href={channel.stream_url} target="_blank" rel="noreferrer" title={channel.stream_url}>{channel.stream_url}</a>
            : <span className="stream-missing">Aucun flux configuré</span>,
        },
        {
          key: "status",
          header: "ÉTAT",
          sortValue: (channel) => channel.is_active ? 1 : 0,
          render: (channel) => <span className={`badge ${channel.is_active ? "badge-free" : "badge-muted"}`}>{channel.is_active ? "Chaîne active" : "Chaîne inactive"}</span>,
        },
        {
          key: "actions",
          header: "ACTIONS",
          align: "right",
          render: (channel) => <div className="channel-row-actions" style={{ justifyContent: "flex-end" }}>
            <button className="table-icon-action edit" type="button" aria-label={`Modifier le flux de ${channel.name}`} title="Modifier le flux" onClick={() => editStream(channel)}><EditIcon size={15} /></button>
          </div>,
        },
      ]}
    />

    {editing && <Modal label={`Modifier le flux de ${editing.name}`} onClose={() => { if (!saving) setEditing(null); }}>
      <section className="card create-card stream-editor-card">
        <div className="create-heading">
          <div><span className="eyebrow muted">SOURCE VIDÉO</span><h2>Modifier le flux — {editing.name}</h2></div>
          <button className="close-button" type="button" aria-label="Fermer" disabled={saving} onClick={() => setEditing(null)}><XIcon size={18} /></button>
        </div>
        <p className="form-hint">Pays : {editing.country.name} ({editing.country.code}). Le serveur chiffre l’URL avant de la stocker et la renvoie déchiffrée uniquement à l’administration autorisée.</p>
        {error && <div className="notice error-notice">{error}</div>}
        <form id="stream-editor-form" className="create-form" onSubmit={saveStream}>
          <label className="form-full-field">Lien du flux vidéo<input autoFocus type="url" required value={streamUrl} onChange={(event) => setStreamUrl(event.target.value)} placeholder="https://serveur/chaine/index.m3u8" /><small className="field-hint">Saisissez l’adresse HLS (.m3u8) ou MPEG-DASH (.mpd) fournie pour cette chaîne.</small></label>
          <label>Format du flux<select required value={streamProtocol} onChange={(event) => setStreamProtocol(event.target.value as "hls" | "dash")}><option value="hls">HLS (.m3u8)</option><option value="dash">MPEG-DASH (.mpd)</option></select></label>
        </form>
        <div className="form-actions modal-footer"><button type="button" className="secondary-button" disabled={saving} onClick={() => setEditing(null)}>Annuler</button><button form="stream-editor-form" type="submit" className="primary-button" disabled={saving}>{saving ? "Enregistrement…" : "Enregistrer le flux"}</button></div>
      </section>
    </Modal>}
  </AdminShell>;
}
