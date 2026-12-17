"use client";

import { FormEvent, useState } from "react";
import { useRouter } from "next/navigation";
import { saveSession } from "./lib/api";
import { ArrowRightIcon } from "./ui/Icons";

const API_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://127.0.0.1:8000/api/v1";

export default function LoginPage() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(""); setLoading(true);
    try {
      const response = await fetch(`${API_URL}/auth/login`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, password }),
      });
      const payload = await response.json();
      if (!response.ok) throw new Error(response.status === 401 ? "Identifiants incorrects." : payload.detail ?? "Connexion impossible.");
      if (!["admin", "superadmin"].includes(payload.user?.role?.toLowerCase())) throw new Error("Ce compte ne possède pas les droits d’administration.");
      saveSession(payload.access_token, payload.refresh_token);
      sessionStorage.setItem("tvchap_admin_user", JSON.stringify(payload.user));
      router.push("/dashboard");
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Connexion impossible.");
    } finally { setLoading(false); }
  }

  return (
    <main className="login-page">
      <section className="login-visual">
        <div className="brand brand-light"><span className="brand-mark">T</span><span>TVChap</span></div>
        <div className="visual-copy"><span className="eyebrow">ESPACE ADMINISTRATEUR</span><h1>Votre plateforme,<br /><em>en un seul endroit.</em></h1><p>Pilotez le catalogue TVChap et gardez une vue claire sur votre plateforme.</p></div>
        <div className="visual-foot"><span className="live-dot" /> Votre espace de gestion TVChap</div>
        <div className="visual-orbit orbit-one" /><div className="visual-orbit orbit-two" />
      </section>
      <section className="login-panel">
        <div className="login-box"><div className="mobile-brand brand"><span className="brand-mark">T</span><span>TVChap</span></div>
          <span className="eyebrow muted">BIENVENUE</span><h2>Connectez-vous</h2><p className="subtext">Utilisez votre compte administrateur pour continuer.</p>
          <form onSubmit={submit} className="login-form">
            <label htmlFor="email">Adresse e-mail</label><input id="email" type="email" autoComplete="username" placeholder="nom@tvchap.com" required value={email} onChange={(e) => setEmail(e.target.value)} />
            <div className="password-label"><label htmlFor="password">Mot de passe</label></div><input id="password" type="password" autoComplete="current-password" placeholder="Votre mot de passe" required value={password} onChange={(e) => setPassword(e.target.value)} />
            {error && <div className="form-error" role="alert">{error}</div>}
            <button className="primary-button login-button" disabled={loading}>{loading ? "Connexion…" : "Se connecter"}<ArrowRightIcon size={17} /></button>
          </form><p className="login-note">Accès réservé aux administrateurs autorisés.</p>
        </div>
      </section>
    </main>
  );
}
