/** Project identity and public site content. Edit this file when creating a project branch. */
export default {
  /** Display name and browser title. */
  name: 'Drillvy',
  shortName: 'Drillvy',
  docsWord: { en: 'Documentation', id: 'Dokumentasi' },
  subtitle: { en: 'Offline-first drilling activity logger', id: 'Pencatat aktivitas pengeboran offline-first' },
  tagline: { en: 'Offline-first drilling activity logger for field crews. Record, edit, and submit activities without a network connection.', id: 'Pencatat aktivitas pengeboran offline-first untuk tim lapangan. Catat, ubah, dan kirim aktivitas tanpa koneksi jaringan.' },
  description: { en: 'Documentation for Drillvy: setup, features, architecture, testing, performance, runbook, and decisions.', id: 'Dokumentasi Drillvy: instalasi, fitur, arsitektur, pengujian, performa, runbook, dan keputusan.' },
  locales: { root: { label: 'English', lang: 'en' }, id: { label: 'Bahasa Indonesia', lang: 'id' } },
  logo: {
    lockup: '/brand/project-lockup.png', lockup2x: '/brand/project-lockup@2x.png',
    lockupLight: '/brand/project-lockup-light.png', lockupLight2x: '/brand/project-lockup-light@2x.png',
    mark: './src/assets/project-mark.png', favicon: '/favicon.png', alt: 'Drillvy',
  },
  hero: {
    title: { en: 'Drillvy Documentation', id: 'Dokumentasi Drillvy' },
    primaryButton: { en: 'Get started', id: 'Mulai', target: '/get-started/' },
    images: [], // Add screenshots only after replacing the placeholder assets.
  },
  nav: [
    { label: 'Get started', labelId: 'Mulai', path: '/get-started/' },
    { label: 'Features', labelId: 'Fitur', path: '/features/' },
    { label: 'Product requirements', labelId: 'Kebutuhan produk', path: '/prd/', more: true },
    { label: 'User flows', labelId: 'Alur pengguna', path: '/user-flows/', more: true },
    { label: 'Data model', labelId: 'Model data', path: '/data-model/', more: true },
    { label: 'Startup flow', labelId: 'Alur startup', path: '/startup-flow/', more: true },
    { label: 'Guides', labelId: 'Panduan', path: '/guides/', more: true },
    { label: 'Concepts', labelId: 'Konsep', path: '/concepts/', more: true },
    { label: 'Reference', labelId: 'Referensi', path: '/reference/', more: true },
    { label: 'Contributing', labelId: 'Kontribusi', path: '/contributing/', more: true },
    { label: 'Project structure', labelId: 'Struktur proyek', path: '/project-structure/', more: true },
    { label: 'Architecture', labelId: 'Arsitektur', path: '/architecture/' },
    { label: 'Testing', labelId: 'Pengujian', path: '/testing/', more: true },
    { label: 'Test reference', labelId: 'Referensi tes', path: '/test-reference/', more: true },
    { label: 'Performance', labelId: 'Performa', path: '/performance/', more: true },
    { label: 'Runbook', labelId: 'Runbook', path: '/runbook/', more: true },
    { label: 'Decisions', labelId: 'Keputusan', path: '/decisions/', more: true },
    { label: 'Screenshots', labelId: 'Tangkapan layar', path: '/screenshots/', more: true },
  ],
  footerText: 'Drillvy documentation',
  repo: { appRepoPath: '../app', releases: { enabled: false } },
  site: undefined,
};
