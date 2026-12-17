"use client";

import type { ReactNode } from "react";
import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { api, AdminUser, Channel, Country, getSavedUser, getTokens } from "../lib/api";
import { AdminShell } from "../ui/AdminShell";
import { ArrowRightIcon, CheckCircleIcon, ClockIcon, CrownIcon, GlobeIcon, SparklesIcon, TvIcon } from "../ui/Icons";

export default function DashboardPage() {
  const router = useRouter();
  const [channels, setChannels] = useState<Channel[]>([]);
  const [countries, setCountries] = useState<Country[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [user, setUser] = useState<AdminUser | null>(null);

  useEffect(() => {
    setUser(getSavedUser());
    if (!getTokens()) { router.replace("/"); return; }
    Promise.all([api<Channel[]>("/admin/catalog/channels"), api<Country[]>("/catalog/countries")])
      .then(([channelData, countryData]) => { setChannels(channelData); setCountries(countryData); })
      .catch((cause) => setError(cause instanceof Error ? cause.message : "Chargement impossible."))
      .finally(() => setLoading(false));
  }, [router]);

  const free = channels.filter((channel) => channel.is_free).length;
  const paid = channels.length - free;
  return <AdminShell active="dashboard" user={user}>
    <div className="page-heading"><div><span className="eyebrow muted">VUE D’ENSEMBLE</span><h1>Bonjour{user?.display_name ? `, ${user.display_name.split(" ")[0]}` : ""} <span className="wave"><SparklesIcon size={20} /></span></h1><p>Voici l’état actuel de votre catalogue TVChap.</p></div><div className="date-chip"><span className="date-icon"><ClockIcon size={14} /></span> Espace d’administration</div></div>
    {error && <div className="notice error-notice">{error} — vérifiez que l’API est démarrée et accessible.</div>}
    <div className="stat-grid">
      <Stat label="Chaînes" value={loading ? "—" : channels.length} hint="Dans le catalogue" icon={<TvIcon size={16} />} tone="blue" />
      <Stat label="Pays actifs" value={loading ? "—" : countries.length} hint="Disponibles sur TVChap" icon={<GlobeIcon size={16} />} tone="violet" />
      <Stat label="Accès gratuit" value={loading ? "—" : free} hint="Chaînes gratuites" icon={<CheckCircleIcon size={16} />} tone="green" />
      <Stat label="Sur abonnement" value={loading ? "—" : paid} hint="Chaînes payantes" icon={<CrownIcon size={16} />} tone="orange" />
    </div>
    <div className="content-grid">
      <section className="card channel-card"><div className="card-heading"><div><span className="eyebrow muted">CATALOGUE</span><h2>Chaînes récemment ajoutées</h2></div><a className="text-link" href="/channels">Voir le catalogue <ArrowRightIcon size={14} /></a></div>
        {loading ? <div className="empty-state">Chargement du catalogue…</div> : channels.length === 0 ? <div className="empty-state">Aucune chaîne dans le catalogue pour le moment.</div> : <div className="table-wrap"><table><thead><tr><th>CHAÎNE</th><th>PAYS</th><th>CATÉGORIES</th><th>ACCÈS</th></tr></thead><tbody>{channels.slice(0, 5).map((channel) => <tr key={channel.id}><td>{channel.logo_url ? <img className="channel-logo" src={channel.logo_url} alt="" /> : <span className="channel-avatar">{channel.name.slice(0, 1).toUpperCase()}</span>}<span className="channel-name">{channel.name}</span></td><td><span className="country-code">{channel.country.code}</span>{channel.country.name}</td><td>{channel.categories.length ? channel.categories.map((c) => c.name).join(", ") : "—"}</td><td><span className={`badge ${channel.is_free ? "badge-free" : "badge-paid"}`}>{channel.is_free ? "Gratuit" : "Abonnement"}</span></td></tr>)}</tbody></table></div>}
      </section>
      <section className="card welcome-card"><div className="welcome-icon"><SparklesIcon size={16} /></div><span className="eyebrow muted">BIENVENUE SUR TVCHAP</span><h2>Le contrôle au<br />même endroit.</h2><p>Gérez le catalogue et préparez l’administration de votre plateforme.</p><a href="/channels" className="primary-button welcome-button">Explorer les chaînes <ArrowRightIcon size={14} /></a><div className="welcome-decoration">TV</div></section>
    </div>
  </AdminShell>;
}

function Stat({ label, value, hint, icon, tone }: { label: string; value: string | number; hint: string; icon: ReactNode; tone: string }) {
  return <article className="card stat-card"><div className={`stat-icon ${tone}`}>{icon}</div><div className="stat-label">{label}</div><div className="stat-value">{value}</div><div className="stat-hint"><span className="hint-dot" />{hint}</div></article>;
}
