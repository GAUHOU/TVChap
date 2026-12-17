export type ActionFeedbackKind = "success" | "error" | "info";

export function showActionFeedback(kind: ActionFeedbackKind, message: string) {
  if (typeof window === "undefined") return;
  window.dispatchEvent(new CustomEvent("tvchap:action-feedback", { detail: { kind, message } }));
}
