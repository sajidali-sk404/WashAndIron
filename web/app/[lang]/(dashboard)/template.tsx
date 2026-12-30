/** Each page rises softly into place. A template is remounted on every visit. */
export default function Template({ children }: { children: React.ReactNode }) {
  return <div className="rise">{children}</div>;
}
