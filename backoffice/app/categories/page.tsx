"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminUser, Category, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { Modal } from "../ui/Modal";
import { PlusIcon, SearchIcon, XIcon } from "../ui/Icons";

export default function CategoriesPage() {
  const router = useRouter();
  const [categories, setCategories] = useState<Category[]>([]);
  const [user, setUser] = useState<AdminUser | null>(null);
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [adding, setAdding] = useState(false);
  const [saving, setSaving] = useState(false);
  const [name, setName] = useState("");
  const [slug, setSlug] = useState("");
  const [description, setDescription] = useState("");
  const [iconUrl, setIconUrl] = useState("");
  const [sortOrder, setSortOrder] = useState("0");
  const [isActive, setIsActive] = useState(true);

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) {
      router.replace("/");
      return;
    }
    api<Category[]>("/admin/catalog/categories")
      .then(setCategories)
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  function updateName(value: string) {
    setName(value);
    setSlug(value.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""));
  }

  async function createCategory(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError("");
    setSaving(true);
    try {
      const created = await api<Category>("/admin/catalog/categories", {
        method: "POST",
        body: JSON.stringify({
          name: name.trim(),
          slug: slug.trim(),
          description: description.trim() || null,
          icon_url: iconUrl.trim() || null,
          sort_order: Number(sortOrder),
          is_active: isActive,
        }),
      });
      setCategories((current) => [...current, created].sort((a, b) => a.sort_order - b.sort_order || a.name.localeCompare(b.name)));
      setAdding(false);
      setName("");
      setSlug("");
      setDescription("");
      setIconUrl("");
      setSortOrder("0");
      setIsActive(true);
      showActionFeedback("success", `La catégorie « ${created.name} » a été créée.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Création impossible.";
      setError(message); showActionFeedback("error", message);
    } finally {
      setSaving(false);
    }
  }

  const shown = categories.filter((category) => `${category.name} ${category.slug} ${category.description ?? ""}`.toLowerCase().includes(query.toLowerCase()));

  return <AdminShell active="categories" user={user}>
    <div className="page-heading">
      <div><span className="eyebrow muted">GESTION DU CATALOGUE</span><h1>Catégories</h1><p>Organisez les chaînes pour faciliter leur découverte.</p></div>
      <button className="primary-button" onClick={() => { setError(""); setAdding(true); }}><PlusIcon size={16} /> Ajouter une catégorie</button>
    </div>
    {error && <div className="notice error-notice">{error}</div>}
    {adding && <Modal label="Ajouter une catégorie" onClose={() => setAdding(false)}><section className="card create-card">
      <div className="create-heading"><div><span className="eyebrow muted">NOUVELLE ENTRÉE</span><h2>Ajouter une catégorie</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => setAdding(false)}><XIcon size={18} /></button></div>
      <form id="category-create-form" className="create-form" onSubmit={createCategory}>
        <label>Nom de la catégorie<input autoFocus required minLength={2} maxLength={100} value={name} onChange={(event) => updateName(event.target.value)} placeholder="Ex. Actualités" /></label>
        <label>Identifiant URL<input required minLength={2} maxLength={120} pattern="[a-z0-9]+(?:-[a-z0-9]+)*" value={slug} onChange={(event) => setSlug(event.target.value)} placeholder="actualites" /></label>
        <label>Description<textarea maxLength={2000} rows={3} value={description} onChange={(event) => setDescription(event.target.value)} placeholder="Description facultative" /></label>
        <label>URL de l’icône<input type="url" maxLength={500} value={iconUrl} onChange={(event) => setIconUrl(event.target.value)} placeholder="https://… (facultatif)" /></label>
        <label>Ordre d’affichage<input type="number" min={0} step={1} value={sortOrder} onChange={(event) => setSortOrder(event.target.value)} /></label>
        <label className="checkbox-label"><input type="checkbox" checked={isActive} onChange={(event) => setIsActive(event.target.checked)} /> Catégorie active</label>
      </form>
      <div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => setAdding(false)}>Annuler</button><button form="category-create-form" type="submit" className="primary-button" disabled={saving}>{saving ? "Enregistrement…" : "Créer la catégorie"}</button></div>
    </section></Modal>}
    <section className="card full-table-card">
      <div className="list-toolbar"><div><h2>Toutes les catégories</h2><span className="muted-text">{loading ? "Chargement…" : `${shown.length} résultat${shown.length > 1 ? "s" : ""}`}</span></div><label className="search-box"><SearchIcon size={15} /><input aria-label="Rechercher une catégorie" placeholder="Rechercher…" value={query} onChange={(event) => setQuery(event.target.value)} /></label></div>
      {loading ? <div className="empty-state">Chargement des catégories…</div> : shown.length === 0 ? <div className="empty-state">{categories.length ? "Aucune catégorie ne correspond à cette recherche." : "Aucune catégorie dans le catalogue pour le moment."}</div> : <div className="table-wrap"><table><thead><tr><th>CATÉGORIE</th><th>IDENTIFIANT</th><th>ORDRE</th><th>STATUT</th></tr></thead><tbody>{shown.map((category) => <tr key={category.id}><td>{category.icon_url && <img className="catalog-flag" src={category.icon_url} alt="" />}<span className="channel-name">{category.name}</span></td><td>{category.slug}</td><td>{category.sort_order}</td><td><span className={`badge ${category.is_active ? "badge-free" : "badge-muted"}`}>{category.is_active ? "Active" : "Inactive"}</span></td></tr>)}</tbody></table></div>}
    </section>
  </AdminShell>;
}
