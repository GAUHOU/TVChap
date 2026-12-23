"use client";

import type { ReactNode } from "react";
import { useRouter } from "next/navigation";
import { AdminUser, clearSession, getTokens } from "../lib/api";
import { ActionFeedback } from "./ActionFeedback";
import {
  ArrowLeftRightIcon,
  BellIcon,
  CreditCardIcon,
  DashboardIcon,
  GlobeIcon,
  LayersIcon,
  LifeBuoyIcon,
  LogOutIcon,
  SettingsIcon,
  TvIcon,
  UsersIcon,
  VideoIcon,
} from "./Icons";

type SectionKey = "dashboard" | "channels" | "programs" | "streams" | "countries" | "categories" | "subscriptions" | "transactions" | "users" | "notifications" | "roles";
type NavItem = { key: SectionKey; label: string; icon: ReactNode; href?: string };

const navGroups: { title: string; items: NavItem[] }[] = [
  {
    title: "Vue générale",
    items: [
      { key: "dashboard", label: "Tableau de bord", icon: <DashboardIcon size={16} />, href: "/dashboard" },
      { key: "channels", label: "Chaînes TV", icon: <TvIcon size={16} />, href: "/channels" },
      { key: "programs", label: "Les programmes", icon: <VideoIcon size={16} />, href: "/programs" },
      { key: "streams", label: "Flux vidéo", icon: <VideoIcon size={16} />, href: "/streams" },
      { key: "countries", label: "Pays", icon: <GlobeIcon size={16} />, href: "/countries" },
      { key: "categories", label: "Catégories", icon: <LayersIcon size={16} />, href: "/categories" },
    ],
  },
  {
    title: "Monétisation",
    items: [
      { key: "subscriptions", label: "Abonnements", icon: <CreditCardIcon size={16} /> },
      { key: "transactions", label: "Transactions", icon: <ArrowLeftRightIcon size={16} /> },
    ],
  },
  {
    title: "Utilisateurs & communication",
    items: [
      { key: "users", label: "Utilisateurs", icon: <UsersIcon size={16} />, href: "/users" },
      { key: "notifications", label: "Notifications", icon: <BellIcon size={16} />, href: "/notifications" },
      { key: "roles", label: "Paramètres & rôles", icon: <SettingsIcon size={16} />, href: "/roles" },
    ],
  },
];

export function AdminShell({ active, user, children }: { active: SectionKey; user: AdminUser | null; children: React.ReactNode }) {
  const router = useRouter();

  async function logout() {
    try {
      const refreshToken = getTokens()?.refreshToken;
      if (refreshToken) {
        await fetch(`${process.env.NEXT_PUBLIC_API_URL ?? "http://127.0.0.1:8000/api/v1"}/auth/logout`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refresh_token: refreshToken }),
        });
      }
    } finally {
      clearSession();
      router.replace("/");
    }
  }

  const name = user?.display_name || user?.email || "Administrateur";
  const activeLabel = navGroups.flatMap((group) => group.items).find((item) => item.key === active)?.label ?? "Administration";

  return (
    <div className="admin-layout">
      <ActionFeedback />
      <aside className="sidebar">
        <a href="/dashboard" className="brand">
          <span className="brand-mark">T</span><span>TVChap</span><span className="admin-tag">ADMIN</span>
        </a>

        <nav className="side-nav" aria-label="Navigation d’administration">
          {navGroups.map((group) => (
            <section className="nav-group" key={group.title}>
              <h2 className="nav-group-title">{group.title}</h2>
              <div className="nav-group-items">
                {group.items.map((item) => {
                  const className = `nav-item${active === item.key ? " selected" : ""}${item.href ? "" : " disabled"}`;
                  const contents = <><span className="nav-icon" aria-hidden="true">{item.icon}</span><span className="nav-label">{item.label}</span>{!item.href && <small>À venir</small>}</>;
                  return item.href
                    ? <a className={className} href={item.href} key={item.key} aria-current={active === item.key ? "page" : undefined}>{contents}</a>
                    : <span className={className} key={item.key} aria-disabled="true" title="Cette rubrique sera disponible dans une prochaine étape">{contents}</span>;
                })}
              </div>
            </section>
          ))}
        </nav>

        <div className="sidebar-bottom">
          <div className="help-card"><span className="help-spark"><LifeBuoyIcon size={18} /></span><strong>Besoin d’aide ?</strong><p>Le centre d’administration TVChap.</p></div>
          <div className="profile-row">
            <div className="profile-avatar">{name.slice(0, 1).toUpperCase()}</div>
            <div className="profile-copy"><strong>{name}</strong><span>{user?.role || "Administrateur"}</span></div>
            <button type="button" className="logout-button" title="Se déconnecter" aria-label="Se déconnecter" onClick={logout}><LogOutIcon size={16} /></button>
          </div>
        </div>
      </aside>

      <main className="main-area">
        <header className="topbar">
          <div className="breadcrumbs">TVChap <span>/</span> Administration <span>/</span> <strong>{activeLabel}</strong></div>
          <div className="topbar-right"><span className="system-status"><i /> API</span><div className="top-avatar">{name.slice(0, 1).toUpperCase()}</div></div>
        </header>
        <div className="main-content">{children}</div>
      </main>
    </div>
  );
}
