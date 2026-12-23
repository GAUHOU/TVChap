"use client";

import { ChangeEvent, FormEvent, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminUser, api, Channel, getSavedUser, getTokens, Program } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { DataTable } from "../ui/DataTable";
import { Modal } from "../ui/Modal";
import { EditIcon, PlusIcon, TrashIcon, XIcon } from "../ui/Icons";

const endpoint = "/admin/catalog/programs";
type UploadedImage = { image_url: string; object_key: string };
type ProgramFilter = "all" | "active" | "inactive";

export default function ProgramsPage() {
  const router = useRouter();
  const [user, setUser] = useState<AdminUser | null>(null);
  const [programs, setPrograms] = useState<Program[]>([]);
  const [channels, setChannels] = useState<Channel[]>([]);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<ProgramFilter>("all");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [createOpen, setCreateOpen] = useState(false);
  const [editing, setEditing] = useState<Program | null>(null);
  const [deleting, setDeleting] = useState<Program | null>(null);
  const [saving, setSaving] = useState(false);
  const [deletingId, setDeletingId] = useState("");
  const [updatingId, setUpdatingId] = useState("");
  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [channelId, setChannelId] = useState("");
  const [schedules, setSchedules] = useState<string[]>([""]);
  const [active, setActive] = useState(true);
  const [presentationFile, setPresentationFile] = useState<File | null>(null);
  const [bannerFile, setBannerFile] = useState<File | null>(null);
  const [presentationPreview, setPresentationPreview] = useState("");
  const [bannerPreview, setBannerPreview] = useState("");

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) {
      router.replace("/");
      return;
    }
    Promise.all([api<Program[]>(endpoint), api<Channel[]>("/admin/catalog/channels")])
      .then(([programData, channelData]) => {
        setPrograms(programData);
        setChannels(channelData);
        setChannelId(channelData[0]?.id ?? "");
      })
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  const shown = useMemo(() => {
    const term = query.trim().toLowerCase();
    return programs.filter((program) => {
      const matchesQuery = `${program.title} ${program.channel.name} ${program.description} ${program.schedules.join(" ")}`.toLowerCase().includes(term);
      const matchesFilter = filter === "all" || (filter === "active" && program.is_active) || (filter === "inactive" && !program.is_active);
      return matchesQuery && matchesFilter;
    });
  }, [filter, programs, query]);

  function resetForm() {
    setTitle(""); setDescription(""); setChannelId(channels[0]?.id ?? "");
    setSchedules([""]); setActive(true);
    setPresentationFile(null); setBannerFile(null); setPresentationPreview(""); setBannerPreview("");
  }

  function openCreate() {
    resetForm(); setEditing(null); setError("");
  }

  function openEdit(program: Program) {
    setEditing(program); setTitle(program.title); setDescription(program.description);
    setChannelId(program.channel_id); setSchedules(program.schedules.length ? [...program.schedules] : [""]);
    setActive(program.is_active);
    setPresentationFile(null); setBannerFile(null);
    setPresentationPreview(program.presentation_image_url); setBannerPreview(program.banner_image_url);
    setError("");
  }

  function closeEditor() {
    setEditing(null); setCreateOpen(false); setError(""); resetForm();
  }

  function chooseFile(kind: "presentation" | "banner", event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0] ?? null;
    if (kind === "presentation") {
      setPresentationFile(file);
      setPresentationPreview(file ? URL.createObjectURL(file) : editing?.presentation_image_url ?? "");
    } else {
      setBannerFile(file);
      setBannerPreview(file ? URL.createObjectURL(file) : editing?.banner_image_url ?? "");
    }
  }

  async function uploadImage(file: File): Promise<UploadedImage> {
    const data = new FormData(); data.append("file", file);
    return api<UploadedImage>("/admin/catalog/program-images", { method: "POST", body: data });
  }

  async function discardUpload(image: UploadedImage | null) {
    if (!image) return;
    await api<void>(`/admin/catalog/program-images/${image.object_key}`, { method: "DELETE" }).catch(() => undefined);
  }

  async function saveProgram(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(""); setSaving(true);
    let uploadedPresentation: UploadedImage | null = null;
    let uploadedBanner: UploadedImage | null = null;
    try {
      if (presentationFile) uploadedPresentation = await uploadImage(presentationFile);
      if (bannerFile) uploadedBanner = await uploadImage(bannerFile);
      const payload = {
        channel_id: channelId,
        title: title.trim(),
        description: description.trim(),
        presentation_image_url: uploadedPresentation?.image_url ?? editing?.presentation_image_url,
        banner_image_url: uploadedBanner?.image_url ?? editing?.banner_image_url,
        schedules: schedules.map((item) => item.trim()),
        is_active: active,
      };
      const saved = await api<Program>(editing ? `${endpoint}/${editing.id}` : endpoint, {
        method: editing ? "PATCH" : "POST", body: JSON.stringify(payload),
      });
      setPrograms((current) => {
        const next = editing ? current.map((item) => item.id === saved.id ? saved : item) : [...current, saved];
        return next.sort((a, b) => a.title.localeCompare(b.title));
      });
      closeEditor();
      if (editing && uploadedPresentation) await removeStoredImage(editing.presentation_image_url).catch(() => undefined);
      if (editing && uploadedBanner) await removeStoredImage(editing.banner_image_url).catch(() => undefined);
      showActionFeedback("success", `Le programme « ${saved.title} » a été ${editing ? "modifié" : "créé"}.`);
    } catch (cause) {
      await Promise.all([discardUpload(uploadedPresentation), discardUpload(uploadedBanner)]);
      const message = cause instanceof Error ? cause.message : "Enregistrement impossible.";
      setError(message); showActionFeedback("error", message);
    } finally {
      setSaving(false);
    }
  }

  async function removeStoredImage(url: string) {
    const match = url.match(/\/media\/program-images\/([a-f0-9]{32}\.(?:png|jpg|webp))(?:$|\?)/);
    if (match) await api<void>(`/admin/catalog/program-images/${match[1]}`, { method: "DELETE" });
  }

  async function deleteProgram(program: Program) {
    setDeletingId(program.id);
    try {
      await api<void>(`${endpoint}/${program.id}`, { method: "DELETE" });
      setPrograms((current) => current.filter((item) => item.id !== program.id));
      setDeleting(null);
      await Promise.all([
        removeStoredImage(program.presentation_image_url).catch(() => undefined),
        removeStoredImage(program.banner_image_url).catch(() => undefined),
      ]);
      showActionFeedback("success", `Le programme « ${program.title} » a été supprimé.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Suppression impossible.";
      setError(message); showActionFeedback("error", message);
    } finally {
      setDeletingId("");
    }
  }

  async function toggleActive(program: Program) {
    setUpdatingId(program.id);
    try {
      const updated = await api<Program>(`${endpoint}/${program.id}`, {
        method: "PATCH", body: JSON.stringify({ is_active: !program.is_active }),
      });
      setPrograms((current) => current.map((item) => item.id === updated.id ? updated : item));
      showActionFeedback("success", `Le programme « ${updated.title} » a été ${updated.is_active ? "activé" : "désactivé"}.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Mise à jour impossible.";
      setError(message); showActionFeedback("error", message);
    } finally {
      setUpdatingId("");
    }
  }

  const editorOpen = editing !== null || createOpen;
  return (
    <AdminShell active="programs" user={user}>
      <div className="page-heading">
        <div><span className="eyebrow muted">GRILLE DES DIFFUSIONS</span><h1>Les programmes</h1><p>Gérez les émissions et leurs horaires par chaîne.</p></div>
        <button className="primary-button" type="button" onClick={() => { openCreate(); setCreateOpen(true); }}><PlusIcon size={16} /> Ajouter un programme</button>
      </div>
      {error && !editorOpen && <div className="notice error-notice">{error}</div>}

      {editorOpen && <Modal label={editing ? "Modifier un programme" : "Ajouter un programme"} onClose={() => { closeEditor(); setCreateOpen(false); }}>
        <section className="card create-card">
          <div className="create-heading"><div><span className="eyebrow muted">{editing ? "MODIFICATION DU PROGRAMME" : "NOUVELLE ENTRÉE"}</span><h2>{editing ? `Modifier ${editing.title}` : "Ajouter un programme"}</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => { closeEditor(); setCreateOpen(false); }}><XIcon size={18} /></button></div>
          <form id="program-editor-form" className="create-form program-editor-form" onSubmit={saveProgram}>
            {error && <div className="notice error-notice form-full-field">{error}</div>}
            <label>Titre du programme<input required minLength={2} maxLength={200} value={title} onChange={(event) => setTitle(event.target.value)} placeholder="Ex. Le journal du soir" /></label>
            <label>Chaîne liée<select required value={channelId} onChange={(event) => setChannelId(event.target.value)}><option value="">Choisir une chaîne</option>{channels.map((channel) => <option key={channel.id} value={channel.id}>{channel.name} · {channel.country.name}{channel.is_active ? "" : " (inactive)"}</option>)}</select></label>
            <fieldset className="program-schedules"><legend>Jour / heure de diffusion</legend>{schedules.map((schedule, index) => <div className="program-schedule-row" key={index}><input required maxLength={120} aria-label={`Jour et heure de diffusion ${index + 1}`} placeholder="Ex. Lundi à 20 h 30" value={schedule} onChange={(event) => setSchedules((current) => current.map((item, row) => row === index ? event.target.value : item))} /><button className="program-schedule-action add" type="button" aria-label="Ajouter un horaire" title="Ajouter un horaire" onClick={() => setSchedules((current) => [...current, ""])}>+</button><button className="program-schedule-action remove" type="button" aria-label={`Supprimer l’horaire ${index + 1}`} title="Supprimer cet horaire" disabled={schedules.length === 1} onClick={() => setSchedules((current) => current.filter((_, row) => row !== index))}>−</button></div>)}</fieldset>
            <label className="program-image-field">Image de présentation <span className="field-hint">PNG, JPEG, WebP, GIF, BMP, TIFF ou AVIF · 10 Mo maximum</span><div className="program-image-control">{presentationPreview ? <img src={presentationPreview} alt="Aperçu de l’image de présentation" /> : <span>Choisir une image</span>}<input type="file" accept=".png,.jpg,.jpeg,.webp,.gif,.bmp,.dib,.tif,.tiff,.avif" required={!editing} onChange={(event) => chooseFile("presentation", event)} /></div></label>
            <label className="program-image-field">Image de bannière <span className="field-hint">PNG, JPEG, WebP, GIF, BMP, TIFF ou AVIF · 10 Mo maximum</span><div className="program-image-control">{bannerPreview ? <img src={bannerPreview} alt="Aperçu de la bannière" /> : <span>Choisir une image</span>}<input type="file" accept=".png,.jpg,.jpeg,.webp,.gif,.bmp,.dib,.tif,.tiff,.avif" required={!editing} onChange={(event) => chooseFile("banner", event)} /></div></label>
            <label className="form-full-field">Description<textarea required minLength={1} maxLength={5000} rows={5} value={description} onChange={(event) => setDescription(event.target.value)} placeholder="Présentez le contenu du programme…" /></label>
            <label className="checkbox-label"><input type="checkbox" checked={active} onChange={(event) => setActive(event.target.checked)} /> Programme actif</label>
          </form>
          <div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => { closeEditor(); setCreateOpen(false); }}>Annuler</button><button form="program-editor-form" type="submit" className="primary-button" disabled={saving || !channels.length}>{saving ? "Enregistrement…" : editing ? "Enregistrer les modifications" : "Créer le programme"}</button></div>
        </section>
      </Modal>}

      {deleting && <Modal label="Confirmer la suppression" onClose={() => setDeleting(null)}><section className="card create-card"><div className="create-heading"><div><span className="eyebrow muted">CONFIRMATION</span><h2>Supprimer le programme ?</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => setDeleting(null)}><XIcon size={18} /></button></div><p className="muted-text">Le programme « {deleting.title} » sera supprimé définitivement.</p><div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => setDeleting(null)}>Annuler</button><button type="button" className="danger-button" disabled={deletingId === deleting.id} onClick={() => deleteProgram(deleting)}>{deletingId === deleting.id ? "Suppression…" : "Supprimer le programme"}</button></div></section></Modal>}

      <DataTable
        title="Tous les programmes"
        rows={shown}
        totalCount={programs.length}
        getRowId={(program) => program.id}
        loading={loading}
        loadingLabel="Chargement des programmes…"
        emptyLabel={programs.length ? "Aucun programme ne correspond à ces filtres." : "Aucun programme enregistré pour le moment."}
        searchQuery={query}
        onSearchChange={setQuery}
        searchPlaceholder="Rechercher un programme, une chaîne…"
        searchAriaLabel="Rechercher un programme"
        exportFilename="tvchap-programmes.csv"
        filters={
          <div className="catalog-filters" role="group" aria-label="Filtrer les programmes" style={{ padding: 0, border: 0, background: "transparent" }}>
            {([["all", "Tous"], ["active", "Actifs"], ["inactive", "Inactifs"]] as [ProgramFilter, string][]).map(([value, label]) => (
              <button type="button" key={value} className={`filter-chip${filter === value ? " selected" : ""}`} aria-pressed={filter === value} onClick={() => setFilter(value)}>{label}</button>
            ))}
          </div>
        }
        bulkActions={[
          {
            label: "Activer la sélection",
            tone: "activate",
            onRun: async (selected) => {
              for (const p of selected.filter((item) => !item.is_active)) {
                await toggleActive(p);
              }
            },
          },
          {
            label: "Désactiver la sélection",
            tone: "deactivate",
            onRun: async (selected) => {
              for (const p of selected.filter((item) => item.is_active)) {
                await toggleActive(p);
              }
            },
          },
        ]}
        columns={[
          {
            key: "title",
            header: "PROGRAMME",
            sortValue: (p) => p.title,
            exportValue: (p) => p.title,
            render: (program) => (
              <div className="program-table-cell">
                <img src={program.presentation_image_url} alt="" />
                <span>
                  <strong>{program.title}</strong>
                  <small>{program.description}</small>
                </span>
              </div>
            ),
          },
          {
            key: "channel",
            header: "CHAÎNE",
            sortValue: (p) => p.channel.name,
            render: (program) => <span className="channel-name">{program.channel.name}</span>,
          },
          {
            key: "schedules",
            header: "JOUR / HEURE",
            sortValue: (p) => p.schedules.join(" · "),
            render: (program) => (
              <div className="program-schedule-pills">
                {program.schedules.map((slot, idx) => (
                  <span className="program-schedule-pill" key={`${program.id}-slot-${idx}`}>{slot}</span>
                ))}
              </div>
            ),
          },
          {
            key: "status",
            header: "STATUT",
            sortValue: (p) => (p.is_active ? "Actif" : "Inactif"),
            render: (program) => (
              <span className={`badge ${program.is_active ? "badge-free" : "badge-muted"}`}>
                {program.is_active ? "Actif" : "Inactif"}
              </span>
            ),
          },
          {
            key: "actions",
            header: "ACTIONS",
            align: "right",
            render: (program) => (
              <div className="channel-row-actions" style={{ justifyContent: "flex-end" }}>
                <button
                  className={`table-action ${program.is_active ? "deactivate" : "activate"}`}
                  type="button"
                  disabled={updatingId === program.id}
                  onClick={() => toggleActive(program)}
                >
                  {updatingId === program.id ? "Mise à jour…" : program.is_active ? "Désactiver" : "Activer"}
                </button>
                <button
                  className="table-icon-action edit"
                  type="button"
                  aria-label={`Modifier ${program.title}`}
                  title="Modifier"
                  onClick={() => openEdit(program)}
                >
                  <EditIcon size={15} />
                </button>
                <button
                  className="table-icon-action delete"
                  type="button"
                  aria-label={`Supprimer ${program.title}`}
                  title="Supprimer"
                  onClick={() => setDeleting(program)}
                >
                  <TrashIcon size={15} />
                </button>
              </div>
            ),
          },
        ]}
      />
    </AdminShell>
  );
}
