"use client";

import { FormEvent, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminUser, Country, getSavedUser, getTokens } from "../lib/api";
import { showActionFeedback } from "../lib/action-feedback";
import { AdminShell } from "../ui/AdminShell";
import { Modal } from "../ui/Modal";
import { PlusIcon, SearchIcon, XIcon } from "../ui/Icons";
import { countryFlag, countryOptions } from "../lib/country-options";

export default function CountriesPage() {
  const router = useRouter();
  const [countries, setCountries] = useState<Country[]>([]);
  const [user, setUser] = useState<AdminUser | null>(null);
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [countriesLoaded, setCountriesLoaded] = useState(false);
  const [adding, setAdding] = useState(false);
  const [saving, setSaving] = useState(false);
  const [updatingId, setUpdatingId] = useState("");
  const [selectedCountryCode, setSelectedCountryCode] = useState("");
  const [slug, setSlug] = useState("");
  const [countryPickerOpen, setCountryPickerOpen] = useState(false);
  const [countrySearch, setCountrySearch] = useState("");

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) {
      router.replace("/");
      return;
    }
    api<Country[]>("/admin/catalog/countries")
      .then((items) => { setCountries(items); setCountriesLoaded(true); })
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  function chooseCountry(code: string) {
    const selected = countryOptions.find((country) => country.code === code);
    if (!selected) return;
    setSelectedCountryCode(selected.code);
    setSlug(selected.name.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""));
    setCountryPickerOpen(false);
    setCountrySearch("");
  }

  async function createCountry(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError("");
    const selected = countryOptions.find((country) => country.code === selectedCountryCode);
    if (!selected) {
      setError("Sélectionnez un pays dans la liste.");
      showActionFeedback("error", "Sélectionnez un pays dans la liste.");
      return;
    }
    if (countries.some((country) => country.code === selected.code || country.slug === slug.trim())) {
      setError("Ce pays est déjà enregistré dans le catalogue.");
      showActionFeedback("error", "Ce pays est déjà enregistré dans le catalogue.");
      return;
    }
    setSaving(true);
    try {
      const created = await api<Country>("/admin/catalog/countries", {
        method: "POST",
        body: JSON.stringify({
          name: selected.name,
          slug: slug.trim(),
          code: selected.code,
          flag_url: null,
          is_active: false,
        }),
      });
      setCountries((current) => [...current, created].sort((a, b) => a.name.localeCompare(b.name)));
      setAdding(false);
      setSelectedCountryCode("");
      setSlug("");
      setCountryPickerOpen(false);
      setCountrySearch("");
      showActionFeedback("success", `Le pays « ${created.name} » a été ajouté.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Création impossible.";
      setError(message); showActionFeedback("error", message);
    } finally {
      setSaving(false);
    }
  }

  async function setCountryActive(country: Country, active: boolean) {
    setError("");
    setUpdatingId(country.id);
    try {
      const updated = await api<Country>(
        `/admin/catalog/countries/${country.id}/${active ? "activate" : "deactivate"}`,
        { method: "POST" },
      );
      setCountries((current) => current.map((item) => item.id === country.id
        ? { ...updated, active_free_channels: item.active_free_channels }
        : item));
      showActionFeedback("success", `Le pays « ${country.name} » a été ${active ? "activé" : "désactivé"}.`);
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : "Mise à jour impossible.";
      setError(message);
      showActionFeedback("error", message);
    } finally {
      setUpdatingId("");
    }
  }

  const selectedCountry = countryOptions.find((country) => country.code === selectedCountryCode);
  const filteredCountries = useMemo(() => {
    const normalized = countrySearch.trim().toLocaleLowerCase("fr");
    return countryOptions.filter((country) => `${country.name} ${country.code}`.toLocaleLowerCase("fr").includes(normalized));
  }, [countrySearch]);
  const existingCountryCodes = new Set(countries.map((country) => country.code.toUpperCase()));
  const shown = countries.filter((country) => `${country.name} ${country.code} ${country.slug}`.toLowerCase().includes(query.toLowerCase()));

  return <AdminShell active="countries" user={user}>
    <div className="page-heading">
      <div><span className="eyebrow muted">GESTION DU CATALOGUE</span><h1>Pays</h1><p>Ajoutez les pays associés aux chaînes diffusées sur TVChap.</p></div>
      <button className="primary-button" disabled={!countriesLoaded} onClick={() => { setError(""); setSelectedCountryCode(""); setSlug(""); setCountryPickerOpen(false); setAdding(true); }}><PlusIcon size={16} /> Ajouter un pays</button>
    </div>
    {error && <div className="notice error-notice">{error}</div>}
    {adding && <Modal label={countryPickerOpen ? "Choisir un pays" : "Ajouter un pays"} onClose={() => setAdding(false)}>
      {countryPickerOpen ? <section className="card create-card country-selection-card">
        <div className="create-heading"><div><span className="eyebrow muted">PAYS ET DRAPEAUX</span><h2>Choisir un pays</h2></div><button className="close-button" type="button" aria-label="Retour au formulaire" onClick={() => setCountryPickerOpen(false)}><XIcon size={18} /></button></div>
        <label className="country-picker-search country-selection-search"><SearchIcon size={15} /><input autoFocus aria-label="Rechercher un pays" placeholder="Rechercher un pays…" value={countrySearch} onChange={(event) => setCountrySearch(event.target.value)} /></label>
        <div className="country-selection-options" role="listbox" aria-label="Pays disponibles">
          {filteredCountries.length ? filteredCountries.map((country) => {
            const alreadyAdded = existingCountryCodes.has(country.code);
            return <button key={country.code} type="button" role="option" aria-selected={selectedCountryCode === country.code} aria-disabled={alreadyAdded} disabled={alreadyAdded} className="country-picker-option" onClick={() => chooseCountry(country.code)}><span className="country-picker-flag">{country.flag}</span><span className="country-picker-name">{country.name}</span><span className="country-picker-code">{alreadyAdded ? "Déjà ajouté" : country.code}</span></button>;
          }) : <div className="country-picker-empty">Aucun pays trouvé.</div>}
        </div>
      </section> : <section className="card create-card">
        <div className="create-heading"><div><span className="eyebrow muted">NOUVELLE ENTRÉE</span><h2>Ajouter un pays</h2></div><button className="close-button" type="button" aria-label="Fermer" onClick={() => setAdding(false)}><XIcon size={18} /></button></div>
        <form id="country-create-form" className="create-form" onSubmit={createCountry}>
          <label className="country-picker-label">Pays et drapeau
            <button type="button" className="country-picker-trigger" aria-haspopup="listbox" aria-expanded="false" onClick={() => { setCountrySearch(""); setCountryPickerOpen(true); }}>
              {selectedCountry ? <><span className="country-picker-flag">{selectedCountry.flag}</span><span className="country-picker-name">{selectedCountry.name}</span><span className="country-picker-code">{selectedCountry.code}</span></> : <span className="country-picker-placeholder">Choisir un pays</span>}
              <span className="country-picker-chevron" aria-hidden="true">⌄</span>
            </button>
          </label>
          <label>Identifiant URL<input required minLength={2} maxLength={140} pattern="[a-z0-9]+(?:-[a-z0-9]+)*" value={slug} onChange={(event) => setSlug(event.target.value)} placeholder="cote-divoire" /></label>
          <p className="form-hint">Le pays sera créé comme inactif. Configurez exactement cinq chaînes gratuites actives avant de l’activer.</p>
        </form>
        <div className="form-actions modal-footer"><button type="button" className="secondary-button" onClick={() => setAdding(false)}>Annuler</button><button form="country-create-form" type="submit" className="primary-button" disabled={saving || !selectedCountry || existingCountryCodes.has(selectedCountry.code)}>{saving ? "Enregistrement…" : "Créer le pays"}</button></div>
      </section>}
    </Modal>}
    <section className="card full-table-card">
      <div className="list-toolbar"><div><h2>Tous les pays</h2><span className="muted-text">{loading ? "Chargement…" : `${shown.length} résultat${shown.length > 1 ? "s" : ""}`}</span></div><label className="search-box"><SearchIcon size={15} /><input aria-label="Rechercher un pays" placeholder="Rechercher…" value={query} onChange={(event) => setQuery(event.target.value)} /></label></div>
      {loading ? <div className="empty-state">Chargement des pays…</div> : shown.length === 0 ? <div className="empty-state">{countries.length ? "Aucun pays ne correspond à cette recherche." : "Aucun pays dans le catalogue pour le moment."}</div> : <div className="table-wrap"><table><thead><tr><th>PAYS</th><th>CODE ISO</th><th>IDENTIFIANT</th><th>CHAÎNES GRATUITES ACTIVES</th><th>STATUT</th><th>ACTIONS</th></tr></thead><tbody>{shown.map((country) => <tr key={country.id}><td><span className="country-row-flag" aria-hidden="true">{countryFlag(country.code)}</span><span className="channel-name">{country.name}</span></td><td><span className="country-code">{country.code}</span></td><td>{country.slug}</td><td><strong>{country.active_free_channels ?? 0}</strong> / 5</td><td><span className={`badge ${country.is_active ? "badge-free" : "badge-muted"}`}>{country.is_active ? "Actif" : "À configurer"}</span></td><td><button type="button" className={`table-action ${country.is_active ? "deactivate" : "activate"}`} disabled={updatingId === country.id} onClick={() => setCountryActive(country, !country.is_active)}>{updatingId === country.id ? "Mise à jour…" : country.is_active ? "Désactiver" : "Activer"}</button></td></tr>)}</tbody></table></div>}
    </section>
  </AdminShell>;
}
