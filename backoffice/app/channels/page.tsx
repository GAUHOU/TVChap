"use client";

import { FormEvent, useEffect, useMemo, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminUser, Category, Channel, Country, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { countryFlag } from "../lib/country-options";
import { AdminShell } from "../ui/AdminShell";
import { DataTable } from "../ui/DataTable";
import { Modal } from "../ui/Modal";
import { EditIcon, PlusIcon, TrashIcon, XIcon } from "../ui/Icons";

type ChannelFilter = "all" | "active" | "inactive" | "free" | "paid";

async function validateChannelImage(file: File, label: string) {
  if (file.size > 10 * 1024 * 1024) throw new Error(`${label} doit faire 10 Mo maximum.`);
  if (!/\.(png|jpe?g|webp|gif|bmp|dib|tif|tiff|avif)$/i.test(file.name)) {
    throw new Error(`${label} : formats acceptés : PNG, JPEG, WebP, GIF, BMP, TIFF et AVIF.`);
  }
  if (typeof createImageBitmap !== "function") return;
  let bitmap: ImageBitmap;
  try {
    bitmap = await createImageBitmap(file);
  } catch {
    throw new Error(`${label} n’est pas une image valide. Choisissez un fichier PNG, JPEG, WebP, GIF, BMP, TIFF ou AVIF.`);
  }
  try {
    if (bitmap.width * bitmap.height > 50_000_000) {
      throw new Error(`${label} dépasse la résolution maximale de 50 mégapixels.`);
    }
  } finally {
    bitmap.close();
  }
}

export default function ChannelsPage() {
  const router = useRouter();
  const [channels, setChannels] = useState<Channel[]>([]);
  const [countries, setCountries] = useState<Country[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<ChannelFilter>("all");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [adding, setAdding] = useState(false);
  const [editingChannel, setEditingChannel] = useState<Channel | null>(null);
  const [deletingChannel, setDeletingChannel] = useState<Channel | null>(null);
  const [saving, setSaving] = useState(false);
  const [updatingId, setUpdatingId] = useState("");
  const [deletingId, setDeletingId] = useState("");
  const [name, setName] = useState("");
  const [slug, setSlug] = useState("");
  const [description, setDescription] = useState("");
  const [logoFile, setLogoFile] = useState<File | null>(null);
  const [logoPreview, setLogoPreview] = useState("");
  const [bannerFiles, setBannerFiles] = useState<(File | null)[]>([null, null, null]);
  const [bannerPreviews, setBannerPreviews] = useState<string[]>([]);
  const [bannerDescriptions, setBannerDescriptions] = useState<string[]>(["", "", ""]);
  const bannerPreviewUrls = useRef<string[]>([]);
  const [streamUrl, setStreamUrl] = useState("");
  const [streamProtocol, setStreamProtocol] = useState<"hls" | "dash" | "">("hls");
  const [countryId, setCountryId] = useState("");
  const [categoryIds, setCategoryIds] = useState<string[]>([]);
  const [isFree, setIsFree] = useState(false);
  const [user, setUser] = useState<AdminUser | null>(null);

  useEffect(() => () => {
    if (logoPreview) URL.revokeObjectURL(logoPreview);
  }, [logoPreview]);

  useEffect(() => () => {
    bannerPreviewUrls.current.filter((url) => url.startsWith("blob:")).forEach((url) => URL.revokeObjectURL(url));
  }, []);

  function clearBannerPreviewUrls() {
    bannerPreviewUrls.current.filter((url) => url.startsWith("blob:")).forEach((url) => URL.revokeObjectURL(url));
    bannerPreviewUrls.current = [];
  }

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) { router.replace("/"); return; }
    Promise.all([
      api<Channel[]>("/admin/catalog/channels"),
      api<Country[]>("/admin/catalog/countries"),
      api<Category[]>("/admin/catalog/categories"),
    ])
      .then(([channelData, countryData, categoryData]) => {
        setChannels(channelData);
        setCountries(countryData);
        setCategories(categoryData);
        setCountryId(countryData[0]?.id ?? "");
      })
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  function resetForm() {
    clearBannerPreviewUrls();
    setName(""); setSlug(""); setDescription(""); setLogoFile(null); setLogoPreview(""); setStreamUrl(""); setStreamProtocol("hls");
    setBannerFiles([null, null, null]); setBannerPreviews([]);
    setBannerDescriptions(["", "", ""]);
    setCountryId(countries[0]?.id ?? ""); setCategoryIds([]); setIsFree(false); setEditingChannel(null);
  }

  function editChannel(channel: Channel) {
    clearBannerPreviewUrls();
    setError(""); setAdding(false); setEditingChannel(channel);
    setName(channel.name); setSlug(channel.slug); setDescription(channel.description ?? "");
    setLogoFile(null); setLogoPreview(channel.logo_url ?? ""); setStreamUrl(channel.stream_url ?? ""); setStreamProtocol(channel.stream_protocol ?? "");
    setBannerFiles([null, null, null]);
    bannerPreviewUrls.current = channel.banner_urls?.slice(0, 3) ?? [];
    setBannerPreviews(bannerPreviewUrls.current);
    setBannerDescriptions([...(channel.banner_descriptions ?? []), "", ""].slice(0, 3));
    setCountryId(channel.country.id); setCategoryIds(channel.categories.map((category) => category.id)); setIsFree(channel.is_free);
  }

  function storedLogoKey(logoUrl: string | null) {
    if (!logoUrl) return null;
    try {
      const path = new URL(logoUrl).pathname;
      if (!path.includes("/api/v1/media/channel-logos/")) return null;
      const key = decodeURIComponent(path.split("/").pop() ?? "");
      return /^[a-f0-9]{32}\.(?:png|jpg|webp)$/.test(key) ? key : null;
    } catch { return null; }
  }

  function storedBannerKey(bannerUrl: string | null) {
    if (!bannerUrl) return null;
    try {
      const path = new URL(bannerUrl).pathname;
      if (!path.includes("/api/v1/media/channel-banners/")) return null;
      const key = decodeURIComponent(path.split("/").pop() ?? "");
      return /^[a-f0-9]{32}\.(?:png|jpg|webp)$/.test(key) ? key : null;
    } catch { return null; }
  }

  function updateName(value: string) {
    setName(value);
    setSlug(value.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""));
  }

  async function saveChannel(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError("");
    const wasEditing = Boolean(editingChannel);
    const savedChannelName = name.trim();
    const duplicate = channels.find((channel) => channel.id !== editingChannel?.id && channel.country.id === countryId && channel.slug === slug.trim());
    if (duplicate) {
      const message = `Une chaîne « ${duplicate.name} » utilise déjà cet identifiant URL dans ce pays.`;
      setError(message); showActionFeedback("error", message);
      return;
    }
    const retainedBannerCount = editingChannel?.banner_urls?.filter(Boolean).length ?? 0;
    const pendingBannerCount = bannerFiles.filter(Boolean).length;
    if (Math.min(3, retainedBannerCount + pendingBannerCount) < 2) {
      const message = "Ajoutez au moins deux bannières à cette chaîne.";
      setError(message); showActionFeedback("error", message);
      return;
    }
    setSaving(true);
    let uploadedLogoKey: string | null = null;
    const uploadedBannerKeys: string[] = [];
    let logoCleanupWarning = "";
    try {
      let logoUrl: string | null = null;
      if (logoFile) {
        await validateChannelImage(logoFile, "Le logo");
        const formData = new FormData();
        formData.append("file", logoFile);
        const uploaded = await api<{ logo_url: string; object_key: string }>("/admin/catalog/channel-logos", { method: "POST", body: formData });
        logoUrl = uploaded.logo_url;
        uploadedLogoKey = uploaded.object_key;
      }
      const bannerUrls = [...(editingChannel?.banner_urls?.slice(0, 3) ?? [])];
      const bannerDescriptionsNext = [...bannerDescriptions];
      for (const [index, file] of bannerFiles.entries()) {
        if (!file) continue;
        await validateChannelImage(file, `La bannière ${index + 1}`);
        const formData = new FormData();
        formData.append("file", file);
        const uploaded = await api<{ banner_url: string; object_key: string }>("/admin/catalog/channel-banners", { method: "POST", body: formData });
        bannerUrls[index] = uploaded.banner_url;
        uploadedBannerKeys.push(uploaded.object_key);
      }
      const bannerEntries = bannerUrls
        .map((url, index) => ({ url, description: bannerDescriptionsNext[index]?.trim() ?? "" }))
        .filter((entry) => Boolean(entry.url))
        .slice(0, 3);
      const finalBannerUrls = bannerEntries.map((entry) => entry.url);
      const finalBannerDescriptions = bannerEntries.map((entry) => entry.description);
      const payload = {
        country_id: countryId,
        name: name.trim(),
        slug: slug.trim(),
        description: description.trim() || null,
        category_ids: categoryIds,
        is_free: isFree,
      };
      if (editingChannel) {
        const editPayload = {
          ...payload,
          ...(logoUrl ? { logo_url: logoUrl } : {}),
          banner_urls: finalBannerUrls,
          banner_descriptions: finalBannerDescriptions,
          ...(streamUrl.trim() ? { stream_url: streamUrl.trim() } : {}),
          ...(streamProtocol ? { stream_protocol: streamProtocol } : {}),
        };
        const updated = await api<Channel>(`/admin/catalog/channels/${editingChannel.id}`, { method: "PATCH", body: JSON.stringify(editPayload) });
        uploadedLogoKey = null;
        uploadedBannerKeys.length = 0;
        setChannels((current) => current.map((item) => item.id === updated.id ? updated : item).sort((a, b) => a.name.localeCompare(b.name)));
        const previousLogoKey = storedLogoKey(editingChannel.logo_url);
        if (logoFile && previousLogoKey && previousLogoKey !== storedLogoKey(logoUrl)) {
          await api<void>(`/admin/catalog/channel-logos/${encodeURIComponent(previousLogoKey)}`, { method: "DELETE" }).catch(() => {
            logoCleanupWarning = "La chaîne a été modifiée, mais l’ancien logo n’a pas pu être supprimé de MinIO.";
          });
        }
        const oldBannerKeys = (editingChannel.banner_urls ?? []).map(storedBannerKey).filter((key): key is string => Boolean(key));
        const currentBannerKeys = finalBannerUrls.map(storedBannerKey).filter((key): key is string => Boolean(key));
        for (const key of oldBannerKeys.filter((item) => !currentBannerKeys.includes(item))) {
          await api<void>(`/admin/catalog/channel-banners/${encodeURIComponent(key)}`, { method: "DELETE" }).catch(() => {
            logoCleanupWarning = "La chaîne a été modifiée, mais une ancienne bannière n’a pas pu être supprimée de MinIO.";
          });
        }
      } else {
        const created = await api<Channel>("/admin/catalog/channels", {
          method: "POST",
          body: JSON.stringify({ ...payload, banner_urls: finalBannerUrls, banner_descriptions: finalBannerDescriptions, logo_url: logoUrl, stream_url: streamUrl.trim(), stream_protocol: streamProtocol || "hls", is_active: false }),
        });
        uploadedLogoKey = null;
        uploadedBannerKeys.length = 0;
        setChannels((current) => [...current, created].sort((a, b) => a.name.localeCompare(b.name)));
      }
      const actionMessage = wasEditing ? `La chaîne « ${savedChannelName} » a été modifiée.` : `La chaîne « ${savedChannelName} » a été créée.`;
      setAdding(false); resetForm();
      showActionFeedback(logoCleanupWarning ? "info" : "success", logoCleanupWarning || actionMessage);
    } catch (cause) {
      if (uploadedLogoKey) {
        await api<void>(`/admin/catalog/channel-logos/${encodeURIComponent(uploadedLogoKey)}`, { method: "DELETE" }).catch(() => undefined);
      }
      await Promise.all(uploadedBannerKeys.map((key) => api<void>(`/admin/catalog/channel-banners/${encodeURIComponent(key)}`, { method: "DELETE" }).catch(() => undefined)));
      const message = cause instanceof Error ? cause.message : "Enregistrement impossible.";
      setError(message);
      showActionFeedback("error", message);
    }
    finally { setSaving(false); }
  }

  async function deleteChannel(channel: Channel) {
    setError(""); setDeletingId(channel.id);
    try {
      await api<void>(`/admin/catalog/channels/${channel.id}`, { method: "DELETE" });
      setChannels((current) => current.filter((item) => item.id !== channel.id));
      setDeletingChannel(null);
      const objectKey = storedLogoKey(channel.logo_url);
      let logoCleanupFailed = false;
      if (objectKey) {
        await api<void>(`/admin/catalog/channel-logos/${encodeURIComponent(objectKey)}`, { method: "DELETE" }).catch(() => {
          logoCleanupFailed = true;
        });
      }
      const bannerKeys = (channel.banner_urls ?? []).map(storedBannerKey).filter((key): key is string => Boolean(key));
      await Promise.all(bannerKeys.map((key) => api<void>(`/admin/catalog/channel-banners/${encodeURIComponent(key)}`, { method: "DELETE" }).catch(() => { logoCleanupFailed = true; })));
      if (logoCleanupFailed) {
        const message = `La chaîne « ${channel.name} » a été supprimée, mais son logo ou une bannière est resté dans MinIO.`;
        setError(message); showActionFeedback("info", message);
      } else {
        showActionFeedback("success", `La chaîne « ${channel.name} » a été supprimée.`);
      }
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Suppression impossible.";
      setError(message); showActionFeedback("error", message);
    }
    finally { setDeletingId(""); }
  }

  async function setChannelActive(channel: Channel, active: boolean) {
    setError(""); setUpdatingId(channel.id);
    try {
      const updated = await api<Channel>(`/admin/catalog/channels/${channel.id}/${active ? "activate" : "deactivate"}`, { method: "POST" });
      setChannels((current) => current.map((item) => item.id === channel.id ? updated : item));
      showActionFeedback("success", `La chaîne « ${channel.name} » a été ${active ? "activée" : "désactivée"}.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Mise à jour impossible.";
      setError(message); showActionFeedback("error", message);
    }
    finally { setUpdatingId(""); }
  }

  const shown = useMemo(() => channels.filter((channel) => {
    const matches = `${channel.name} ${channel.country.name} ${channel.country.code} ${channel.categories.map((category) => category.name).join(" ")}`.toLowerCase().includes(query.toLowerCase());
    return matches && (filter === "all" || (filter === "active" && channel.is_active) || (filter === "inactive" && !channel.is_active) || (filter === "free" && channel.is_free) || (filter === "paid" && !channel.is_free));
  }), [channels, filter, query]);

  return <AdminShell active="channels" user={user}>
    <div className="page-heading"><div><span className="eyebrow muted">GESTION DU CATALOGUE</span><h1>Chaînes TV</h1><p>Consultez, ajoutez et gérez les chaînes du catalogue.</p></div><button className="primary-button" disabled={loading || countries.length === 0} onClick={() => { setError(""); resetForm(); setAdding(true); }}><PlusIcon size={16} /> Ajouter une chaîne</button></div>
    {error && <div className="notice error-notice">{error}</div>}
    {(adding || editingChannel) && <Modal label={editingChannel ? "Modifier une chaîne" : "Ajouter une chaîne"} onClose={() => { setAdding(false); resetForm(); }}><section className="card create-card">
      <div className="create-heading"><div><span className="eyebrow muted">{editingChannel ? "MODIFICATION DU CATALOGUE" : "NOUVELLE ENTRÉE"}</span><h2>{editingChannel ? `Modifier ${editingChannel.name}` : "Ajouter une chaîne"}</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => { setAdding(false); resetForm(); }}><XIcon size={18} /></button></div>
      {error && <div className="notice error-notice">{error}</div>}
      <form id="channel-editor-form" className="create-form channel-create-form" onSubmit={saveChannel}>
        <label>Nom de la chaîne<input autoFocus required minLength={2} maxLength={160} value={name} onChange={(event) => updateName(event.target.value)} placeholder="Ex. TVChap Info" /></label>
        <label>Identifiant URL<input required minLength={2} maxLength={180} pattern="[a-z0-9]+(?:-[a-z0-9]+)*" value={slug} onChange={(event) => setSlug(event.target.value)} placeholder="tvchap-info" /></label>
        <label>Pays<select required value={countryId} onChange={(event) => setCountryId(event.target.value)}>{countries.map((country) => <option key={country.id} value={country.id}>{countryFlag(country.code)} {country.name} ({country.code})</option>)}</select></label>
        <label className="logo-upload-field form-full-field">Logo de la chaîne (PNG, JPEG, WebP, GIF, BMP, TIFF ou AVIF · 10 Mo maximum)
          <div className="logo-image-control">
            {logoPreview ? <img className="logo-image-preview" src={logoPreview} alt="Aperçu du logo sélectionné" /> : <div className="banner-image-empty"><PlusIcon size={19} /><strong>Choisir le logo</strong><small>PNG, JPEG, WebP, GIF, BMP, TIFF ou AVIF</small></div>}
            <span className="banner-image-overlay">{logoPreview ? "Remplacer le logo" : "Parcourir les fichiers"}</span>
            <input className="logo-file-input" type="file" accept=".png,.jpg,.jpeg,.webp,.gif,.bmp,.dib,.tif,.tiff,.avif" required={!editingChannel} onChange={(event) => { const file = event.target.files?.[0] ?? null; setLogoFile(file); setLogoPreview(file ? URL.createObjectURL(file) : editingChannel?.logo_url ?? ""); }} />
          </div>
          <small className="field-hint">Les images très grandes sont réduites automatiquement avant leur stockage.</small>
          {logoFile && <small className="banner-file-name">{logoFile.name}</small>}
        </label>
        <fieldset className="channel-banners-field">
          <legend>Bannières de la chaîne</legend>
          <small className="field-hint">Ajoutez au moins deux images (trois maximum). Elles seront stockées dans MinIO.</small>
          <div className="channel-banners-grid">
            {[0, 1, 2].map((index) => (
              <div className="banner-upload" key={index}>
                <label className="banner-upload-title" htmlFor={`banner-file-${index}`}>
                  Bannière {index + 1}<span>{index < 2 ? "Requise" : "Facultative"}</span>
                </label>
                <div className="banner-image-control">
                  {bannerPreviews[index]
                    ? <img className="banner-preview" src={bannerPreviews[index]} alt={`Aperçu de la bannière ${index + 1}`} />
                    : <div className="banner-image-empty"><PlusIcon size={22} /><strong>Choisir une image</strong><small>PNG, JPEG, WebP, GIF, BMP, TIFF ou AVIF</small></div>}
                  <span className="banner-image-overlay">{bannerPreviews[index] ? "Remplacer l’image" : "Parcourir les fichiers"}</span>
                  <input
                    id={`banner-file-${index}`}
                    className="banner-file-input"
                    type="file"
                    accept=".png,.jpg,.jpeg,.webp,.gif,.bmp,.dib,.tif,.tiff,.avif"
                    aria-label={`Choisir la bannière ${index + 1}`}
                    onChange={(event) => {
                      const file = event.target.files?.[0] ?? null;
                      const previews = [...bannerPreviewUrls.current];
                      if (previews[index]?.startsWith("blob:")) URL.revokeObjectURL(previews[index]);
                      previews[index] = file ? URL.createObjectURL(file) : editingChannel?.banner_urls?.[index] ?? "";
                      bannerPreviewUrls.current = previews;
                      setBannerFiles((current) => current.map((item, itemIndex) => itemIndex === index ? file : item));
                      setBannerPreviews(previews);
                    }}
                  />
                </div>
                {bannerFiles[index] && <small className="banner-file-name">{bannerFiles[index]?.name}</small>}
                <textarea
                  aria-label={`Description de la bannière ${index + 1}`}
                  rows={2}
                  maxLength={2000}
                  value={bannerDescriptions[index] ?? ""}
                  onChange={(event) => setBannerDescriptions((current) => current.map((description, itemIndex) => itemIndex === index ? event.target.value : description))}
                  placeholder={`Description de la bannière ${index + 1}`}
                />
              </div>
            ))}
          </div>
        </fieldset>
        <label className="form-full-field">Lien du flux vidéo (API)<input type="url" required={!editingChannel} value={streamUrl} onChange={(event) => setStreamUrl(event.target.value)} placeholder="https://serveur/chaine/index.m3u8" /><small className="field-hint">{editingChannel ? "Le lien actuel est affiché et peut être remplacé. Il sera chiffré avant son enregistrement." : "L’URL sera chiffrée avant son enregistrement."}</small></label>
        <label>Format du flux<select required={!editingChannel} value={streamProtocol} onChange={(event) => setStreamProtocol(event.target.value as "hls" | "dash" | "")}><option value="">{editingChannel ? "Conserver le format actuel" : "Choisir un format"}</option><option value="hls">HLS (.m3u8)</option><option value="dash">MPEG-DASH (.mpd)</option></select></label>
        <label className="form-full-field channel-description-field">Description<textarea className="channel-description" maxLength={2000} rows={6} value={description} onChange={(event) => setDescription(event.target.value)} placeholder="Description facultative" /></label>
        <fieldset className="category-checks"><legend>Catégories</legend>{categories.length ? categories.map((category) => <label className="category-check-option" key={category.id}><input type="checkbox" disabled={!category.is_active && (!editingChannel || !categoryIds.includes(category.id))} checked={categoryIds.includes(category.id)} onChange={(event) => setCategoryIds((current) => event.target.checked ? [...current, category.id] : current.filter((id) => id !== category.id))} /><span className="category-check-name">{category.name}</span>{!category.is_active && <small>Inactive</small>}</label>) : <span className="muted-text">Aucune catégorie disponible.</span>}</fieldset>
        <label className="checkbox-label"><input type="checkbox" checked={isFree} onChange={(event) => setIsFree(event.target.checked)} /> Chaîne gratuite</label>
        <p className="form-hint">{editingChannel ? "Les modifications du logo sont stockées dans MinIO. Le flux existant est conservé si vous laissez son champ vide." : "Le logo sera stocké dans MinIO. La chaîne sera créée inactive; le lien du flux sera enregistré chiffré et utilisé par le lecteur après activation."}</p>
      </form>
      <div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => { setAdding(false); resetForm(); }}>Annuler</button><button form="channel-editor-form" type="submit" className="primary-button" disabled={saving || !countryId}>{saving ? "Enregistrement…" : editingChannel ? "Enregistrer les modifications" : "Créer la chaîne"}</button></div>
    </section></Modal>}
    {deletingChannel && <Modal label="Confirmer la suppression" onClose={() => setDeletingChannel(null)}><section className="card create-card">
      <div className="create-heading"><div><span className="eyebrow muted">SUPPRESSION</span><h2>Supprimer {deletingChannel.name} ?</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => setDeletingChannel(null)}><XIcon size={18} /></button></div>
      <p className="form-hint">Cette suppression est définitive. Si la chaîne est liée à des droits de diffusion ou à des historiques, le serveur la protégera et vous pourrez la désactiver à la place.</p>
      {error && <div className="notice error-notice">{error}</div>}
      <div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => setDeletingChannel(null)}>Annuler</button><button type="button" className="danger-button" disabled={deletingId === deletingChannel.id} onClick={() => deleteChannel(deletingChannel)}>{deletingId === deletingChannel.id ? "Suppression…" : "Supprimer définitivement"}</button></div>
    </section></Modal>}
    <DataTable
      title="Toutes les chaînes"
      rows={shown}
      totalCount={channels.length}
      getRowId={(channel) => channel.id}
      loading={loading}
      loadingLabel="Chargement du catalogue…"
      emptyLabel={channels.length ? "Aucune chaîne ne correspond à ces filtres." : "Aucune chaîne dans le catalogue pour le moment."}
      searchQuery={query}
      onSearchChange={setQuery}
      searchPlaceholder="Rechercher une chaîne, un pays…"
      searchAriaLabel="Rechercher une chaîne"
      exportFilename="tvchap-chaines.csv"
      filters={
        <div className="catalog-filters" role="group" aria-label="Filtrer les chaînes" style={{ padding: 0, border: 0, background: "transparent" }}>
          {([["all", "Toutes"], ["active", "Actives"], ["inactive", "Inactives"], ["free", "Gratuites"], ["paid", "Payantes"]] as [ChannelFilter, string][]).map(([value, label]) => (
            <button type="button" key={value} className={`filter-chip${filter === value ? " selected" : ""}`} aria-pressed={filter === value} onClick={() => setFilter(value)}>{label}</button>
          ))}
        </div>
      }
      bulkActions={[
        {
          label: "Activer la sélection",
          tone: "activate",
          onRun: async (selected) => {
            for (const ch of selected.filter((c) => !c.is_active)) {
              await setChannelActive(ch, true);
            }
          },
        },
        {
          label: "Désactiver la sélection",
          tone: "deactivate",
          onRun: async (selected) => {
            for (const ch of selected.filter((c) => c.is_active)) {
              await setChannelActive(ch, false);
            }
          },
        },
      ]}
      columns={[
        {
          key: "name",
          header: "CHAÎNE",
          sortValue: (c) => c.name,
          render: (channel) => (
            <>
              {channel.logo_url ? <img className="channel-logo" src={channel.logo_url} alt="" /> : <span className="channel-avatar">{channel.name.slice(0, 1).toUpperCase()}</span>}
              <span className="channel-name">{channel.name}</span>
            </>
          ),
        },
        {
          key: "country",
          header: "PAYS",
          sortValue: (c) => c.country.name,
          render: (channel) => (
            <>
              <span className="country-code">{channel.country.code}</span>
              {channel.country.name}
            </>
          ),
        },
        {
          key: "categories",
          header: "CATÉGORIES",
          sortValue: (c) => c.categories.map((cat) => cat.name).join(", "),
          render: (channel) => channel.categories.length ? channel.categories.map((category) => category.name).join(", ") : "—",
        },
        {
          key: "access",
          header: "ACCÈS",
          sortValue: (c) => (c.is_free ? "Gratuite" : "Payante"),
          render: (channel) => (
            <span className={`badge ${channel.is_free ? "badge-free" : "badge-paid"}`}>{channel.is_free ? "Gratuite" : "Payante"}</span>
          ),
        },
        {
          key: "status",
          header: "STATUT",
          sortValue: (c) => (c.is_active ? "Active" : "Inactive"),
          render: (channel) => (
            <span className={`badge ${channel.is_active ? "badge-free" : "badge-muted"}`}>{channel.is_active ? "Active" : "Inactive"}</span>
          ),
        },
        {
          key: "actions",
          header: "ACTIONS",
          align: "right",
          render: (channel) => (
            <div className="channel-row-actions" style={{ justifyContent: "flex-end" }}>
              <button className={`table-action ${channel.is_active ? "deactivate" : "activate"}`} type="button" disabled={updatingId === channel.id} onClick={() => setChannelActive(channel, !channel.is_active)}>
                {updatingId === channel.id ? "…" : channel.is_active ? "Désactiver" : "Activer"}
              </button>
              <button className="table-icon-action edit" type="button" aria-label={`Modifier ${channel.name}`} title="Modifier" onClick={() => editChannel(channel)}>
                <EditIcon size={15} />
              </button>
              <button className="table-icon-action delete" type="button" aria-label={`Supprimer ${channel.name}`} title="Supprimer" disabled={deletingId === channel.id} onClick={() => setDeletingChannel(channel)}>
                <TrashIcon size={15} />
              </button>
            </div>
          ),
        },
      ]}
    />
  </AdminShell>;
}
