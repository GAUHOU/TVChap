"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminUser, Category, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { DataTable } from "../ui/DataTable";
import { Modal } from "../ui/Modal";
import {
  EditIcon,
  PlusIcon,
  TrashIcon,
  XIcon,
} from "../ui/Icons";

const categoriesEndpoint = "/admin/catalog/categories";

export default function CategoriesPage() {
  const router = useRouter();
  const [categories, setCategories] = useState<Category[]>([]);
  const [user, setUser] = useState<AdminUser | null>(null);
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [adding, setAdding] = useState(false);
  const [editingCategory, setEditingCategory] = useState<Category | null>(null);
  const [deletingCategory, setDeletingCategory] = useState<Category | null>(null);
  const [saving, setSaving] = useState(false);
  const [deletingId, setDeletingId] = useState("");
  const [updatingId, setUpdatingId] = useState("");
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
    api<Category[]>(categoriesEndpoint)
      .then(setCategories)
      .catch((cause) =>
        setError(cause instanceof Error ? cause.message : "Chargement impossible."),
      )
      .finally(() => setLoading(false));
  }, [router]);

  function resetForm() {
    setName("");
    setSlug("");
    setDescription("");
    setIconUrl("");
    setSortOrder("0");
    setIsActive(true);
  }

  function closeEditor() {
    setAdding(false);
    setEditingCategory(null);
    setError("");
  }

  function openCreate() {
    resetForm();
    setEditingCategory(null);
    setError("");
    setAdding(true);
  }

  function openEdit(category: Category) {
    setName(category.name);
    setSlug(category.slug);
    setDescription(category.description ?? "");
    setIconUrl(category.icon_url ?? "");
    setSortOrder(String(category.sort_order));
    setIsActive(category.is_active);
    setError("");
    setAdding(false);
    setEditingCategory(category);
  }

  function updateName(value: string) {
    setName(value);
    setSlug(
      value
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase()
        .trim()
        .replace(/[^a-z0-9]+/g, "-")
        .replace(/^-|-$/g, ""),
    );
  }

  async function saveCategory(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError("");
    setSaving(true);
    const editing = editingCategory !== null;
    try {
      const saved = await api<Category>(
        editing ? `${categoriesEndpoint}/${editingCategory.id}` : categoriesEndpoint,
        {
          method: editing ? "PATCH" : "POST",
          body: JSON.stringify({
            name: name.trim(),
            slug: slug.trim(),
            description: description.trim() || null,
            icon_url: iconUrl.trim() || null,
            sort_order: Number(sortOrder),
            is_active: isActive,
          }),
        },
      );
      setCategories((current) => {
        const updated = editing
          ? current.map((category) =>
              category.id === saved.id ? saved : category,
            )
          : [...current, saved];
        return updated.sort(
          (a, b) => a.sort_order - b.sort_order || a.name.localeCompare(b.name),
        );
      });
      closeEditor();
      resetForm();
      showActionFeedback(
        "success",
        editing
          ? `La catégorie « ${saved.name} » a été modifiée.`
          : `La catégorie « ${saved.name} » a été créée.`,
      );
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Enregistrement impossible.";
      setError(message);
      showActionFeedback("error", message);
    } finally {
      setSaving(false);
    }
  }

  async function deleteCategory(category: Category) {
    setError("");
    setDeletingId(category.id);
    try {
      await api<void>(`${categoriesEndpoint}/${category.id}`, { method: "DELETE" });
      setCategories((current) => current.filter((item) => item.id !== category.id));
      setDeletingCategory(null);
      showActionFeedback("success", `La catégorie « ${category.name} » a été supprimée.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Suppression impossible.";
      setError(message);
      showActionFeedback("error", message);
    } finally {
      setDeletingId("");
    }
  }

  async function setCategoryActive(category: Category, active: boolean) {
    setError("");
    setUpdatingId(category.id);
    try {
      const updated = await api<Category>(`${categoriesEndpoint}/${category.id}`, {
        method: "PATCH",
        body: JSON.stringify({ is_active: active }),
      });
      setCategories((current) =>
        current.map((item) => (item.id === updated.id ? updated : item)),
      );
      showActionFeedback(
        "success",
        `La catégorie « ${updated.name} » a été ${active ? "activée" : "désactivée"}.`,
      );
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Mise à jour impossible.";
      setError(message);
      showActionFeedback("error", message);
    } finally {
      setUpdatingId("");
    }
  }

  const shown = categories.filter((category) =>
    `${category.name} ${category.slug} ${category.description ?? ""}`
      .toLowerCase()
      .includes(query.toLowerCase()),
  );
  const editorOpen = adding || editingCategory !== null;

  return (
    <AdminShell active="categories" user={user}>
      <div className="page-heading">
        <div>
          <span className="eyebrow muted">GESTION DU CATALOGUE</span>
          <h1>Catégories</h1>
          <p>Organisez les chaînes pour faciliter leur découverte.</p>
        </div>
        <button className="primary-button" onClick={openCreate}>
          <PlusIcon size={16} /> Ajouter une catégorie
        </button>
      </div>
      {error && !editorOpen && <div className="notice error-notice">{error}</div>}

      {editorOpen && (
        <Modal
          label={editingCategory ? "Modifier une catégorie" : "Ajouter une catégorie"}
          onClose={closeEditor}
        >
          <section className="card create-card">
            <div className="create-heading">
              <div>
                <span className="eyebrow muted">
                  {editingCategory ? "MODIFICATION DU CATALOGUE" : "NOUVELLE ENTRÉE"}
                </span>
                <h2>{editingCategory ? `Modifier ${editingCategory.name}` : "Ajouter une catégorie"}</h2>
              </div>
              <button className="close-button" type="button" aria-label="Fermer" onClick={closeEditor}>
                <XIcon size={18} />
              </button>
            </div>
            <form id="category-editor-form" className="create-form" onSubmit={saveCategory}>
              {error && <div className="notice error-notice form-full-field">{error}</div>}
              <label>
                Nom de la catégorie
                <input
                  autoFocus
                  required
                  minLength={2}
                  maxLength={100}
                  value={name}
                  onChange={(event) => updateName(event.target.value)}
                  placeholder="Ex. Actualités"
                />
              </label>
              <label>
                Identifiant URL
                <input
                  required
                  minLength={2}
                  maxLength={120}
                  pattern="[a-z0-9]+(?:-[a-z0-9]+)*"
                  value={slug}
                  onChange={(event) => setSlug(event.target.value)}
                  placeholder="actualites"
                />
              </label>
              <label>
                Description
                <textarea
                  maxLength={2000}
                  rows={3}
                  value={description}
                  onChange={(event) => setDescription(event.target.value)}
                  placeholder="Description facultative"
                />
              </label>
              <label>
                URL de l’icône
                <input
                  type="url"
                  maxLength={500}
                  value={iconUrl}
                  onChange={(event) => setIconUrl(event.target.value)}
                  placeholder="https://… (facultatif)"
                />
              </label>
              <label>
                Ordre d’affichage
                <input
                  type="number"
                  min={0}
                  step={1}
                  value={sortOrder}
                  onChange={(event) => setSortOrder(event.target.value)}
                />
              </label>
              <label className="checkbox-label">
                <input type="checkbox" checked={isActive} onChange={(event) => setIsActive(event.target.checked)} />
                Catégorie active
              </label>
            </form>
            <div className="form-actions modal-footer">
              <button type="button" className="secondary-button" onClick={closeEditor}>Annuler</button>
              <button form="category-editor-form" type="submit" className="primary-button" disabled={saving}>
                {saving ? "Enregistrement…" : editingCategory ? "Enregistrer les modifications" : "Créer la catégorie"}
              </button>
            </div>
          </section>
        </Modal>
      )}

      {deletingCategory && (
        <Modal label="Confirmer la suppression" onClose={() => setDeletingCategory(null)}>
          <section className="card create-card">
            <div className="create-heading">
              <div>
                <span className="eyebrow muted">CONFIRMATION</span>
                <h2>Supprimer la catégorie ?</h2>
              </div>
              <button className="close-button" type="button" aria-label="Fermer" onClick={() => setDeletingCategory(null)}>
                <XIcon size={18} />
              </button>
            </div>
            <p className="muted-text">
              La catégorie « {deletingCategory.name} » sera supprimée et retirée des chaînes qui l’utilisent.
            </p>
            <div className="form-actions modal-footer">
              <button type="button" className="secondary-button" onClick={() => setDeletingCategory(null)}>Annuler</button>
              <button
                type="button"
                className="danger-button"
                disabled={deletingId === deletingCategory.id}
                onClick={() => deleteCategory(deletingCategory)}
              >
                {deletingId === deletingCategory.id ? "Suppression…" : "Supprimer la catégorie"}
              </button>
            </div>
          </section>
        </Modal>
      )}

      <DataTable
        title="Toutes les catégories"
        rows={shown}
        totalCount={categories.length}
        getRowId={(category) => category.id}
        loading={loading}
        loadingLabel="Chargement des catégories…"
        emptyLabel={categories.length ? "Aucune catégorie ne correspond à cette recherche." : "Aucune catégorie dans le catalogue pour le moment."}
        searchQuery={query}
        onSearchChange={setQuery}
        searchPlaceholder="Rechercher une catégorie…"
        searchAriaLabel="Rechercher une catégorie"
        exportFilename="tvchap-categories.csv"
        bulkActions={[
          {
            label: "Activer la sélection",
            tone: "activate",
            onRun: async (selected) => {
              for (const cat of selected.filter((c) => !c.is_active)) {
                await setCategoryActive(cat, true);
              }
            },
          },
          {
            label: "Désactiver la sélection",
            tone: "deactivate",
            onRun: async (selected) => {
              for (const cat of selected.filter((c) => c.is_active)) {
                await setCategoryActive(cat, false);
              }
            },
          },
        ]}
        columns={[
          {
            key: "name",
            header: "CATÉGORIE",
            sortValue: (c) => c.name,
            render: (category) => (
              <>
                {category.icon_url && <img className="catalog-flag" src={category.icon_url} alt="" />}
                <span className="channel-name">{category.name}</span>
              </>
            ),
          },
          {
            key: "slug",
            header: "IDENTIFIANT",
            sortValue: (c) => c.slug,
            render: (category) => category.slug,
          },
          {
            key: "order",
            header: "ORDRE",
            sortValue: (c) => c.sort_order,
            render: (category) => category.sort_order,
          },
          {
            key: "status",
            header: "STATUT",
            sortValue: (c) => (c.is_active ? "Active" : "Inactive"),
            render: (category) => (
              <span className={`badge ${category.is_active ? "badge-free" : "badge-muted"}`}>
                {category.is_active ? "Active" : "Inactive"}
              </span>
            ),
          },
          {
            key: "actions",
            header: "ACTIONS",
            align: "right",
            render: (category) => (
              <div className="channel-row-actions" style={{ justifyContent: "flex-end" }}>
                <button
                  className={`table-action ${category.is_active ? "deactivate" : "activate"}`}
                  type="button"
                  disabled={updatingId === category.id}
                  onClick={() => setCategoryActive(category, !category.is_active)}
                >
                  {updatingId === category.id ? "Mise à jour…" : category.is_active ? "Désactiver" : "Activer"}
                </button>
                <button
                  className="table-icon-action edit"
                  type="button"
                  aria-label={`Modifier ${category.name}`}
                  title="Modifier"
                  onClick={() => openEdit(category)}
                >
                  <EditIcon size={15} />
                </button>
                <button
                  className="table-icon-action delete"
                  type="button"
                  aria-label={`Supprimer ${category.name}`}
                  title="Supprimer"
                  disabled={deletingId === category.id}
                  onClick={() => setDeletingCategory(category)}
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
