import type { Metadata } from "next";
import localFont from "next/font/local";
import "./globals.css";
import { AppStoreProvider } from "@/lib/store";
import { AppShell } from "@/components/AppShell";

const lexend = localFont({
  src: [
    { path: "./fonts/Lexend-Regular.ttf", weight: "400", style: "normal" },
    { path: "./fonts/Lexend-Medium.ttf", weight: "500", style: "normal" },
    { path: "./fonts/Lexend-SemiBold.ttf", weight: "600", style: "normal" },
    { path: "./fonts/Lexend-Bold.ttf", weight: "700", style: "normal" },
    { path: "./fonts/Lexend-ExtraBold.ttf", weight: "800", style: "normal" },
  ],
  variable: "--font-lexend",
  display: "swap",
});

export const metadata: Metadata = {
  title: "DeckLearn — Master German A1 to C2",
  description:
    "Interactive German A1–C2 vocabulary, 69 structured grammar chapters, smart spaced-repetition flashcards, 6-option quizzes, mini-games, and clear German audio.",
  manifest: "/manifest.json",
  appleWebApp: {
    capable: true,
    statusBarStyle: "default",
    title: "DeckLearn",
  },
  icons: {
    icon: "/icon/app_icon.png",
    apple: "/icon/app_icon.png",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={lexend.variable} suppressHydrationWarning>
      <body className="min-h-screen antialiased selection:bg-[#7A63C9]/20">
        <AppStoreProvider>
          <AppShell>{children}</AppShell>
        </AppStoreProvider>
      </body>
    </html>
  );
}
