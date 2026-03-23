import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Loagun",
  description: "로스트아크 정보 서비스",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="ko">
      <body>{children}</body>
    </html>
  );
}
