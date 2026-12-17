import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "TVChap | Administration",
  description: "Espace d'administration de TVChap",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="fr"><body>{children}</body></html>;
}
