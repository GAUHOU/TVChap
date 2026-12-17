"use client";

import { useEffect, useState } from "react";
import { ActionFeedbackKind } from "../lib/action-feedback";
import { XIcon } from "./Icons";

type Feedback = { kind: ActionFeedbackKind; message: string; id: number };

export function ActionFeedback() {
  const [feedback, setFeedback] = useState<Feedback | null>(null);

  useEffect(() => {
    function receive(event: Event) {
      const detail = (event as CustomEvent<{ kind: ActionFeedbackKind; message: string }>).detail;
      setFeedback({ ...detail, id: Date.now() });
    }
    window.addEventListener("tvchap:action-feedback", receive);
    return () => window.removeEventListener("tvchap:action-feedback", receive);
  }, []);

  useEffect(() => {
    if (!feedback) return;
    const timeout = window.setTimeout(() => setFeedback(null), 5000);
    return () => window.clearTimeout(timeout);
  }, [feedback]);

  if (!feedback) return null;
  const title = feedback.kind === "success" ? "Action réussie" : feedback.kind === "error" ? "Échec de l’action" : "Information";
  return (
    <div className={`action-toast ${feedback.kind}`} role={feedback.kind === "error" ? "alert" : "status"} aria-live="polite">
      <span className="action-toast-indicator" aria-hidden="true">{feedback.kind === "success" ? "✓" : feedback.kind === "error" ? "!" : "i"}</span>
      <span className="action-toast-copy"><strong>{title}</strong><span>{feedback.message}</span></span>
      <button type="button" aria-label="Fermer la notification" onClick={() => setFeedback(null)}><XIcon size={15} /></button>
    </div>
  );
}
