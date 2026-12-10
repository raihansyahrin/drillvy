import siteConfig from './src/site.config.mjs';
import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import mermaid from 'astro-mermaid';
import starlightThemeSix from '@six-tech/starlight-theme-six';

// mermaid() must come before starlight()
export default defineConfig({
  // Six theme CSS has a selector lightningcss rejects when minifying; skip CSS minify.
  vite: { build: { cssMinify: false } },
  site: siteConfig.site,
  integrations: [
    mermaid({ autoTheme: true }),
    starlight({
      title: siteConfig.name,
      favicon: siteConfig.logo.favicon,
      head: [
        // noindex until go-public (remove this entry then)
        { tag: 'meta', attrs: { name: 'robots', content: 'noindex, nofollow' } },
        {
          tag: 'script',
          content:
            "(() => { try { var v = localStorage.getItem('starlight-theme'); var t = (v === 'light' || v === 'dark') ? v : (matchMedia('(prefers-color-scheme: light)').matches ? 'light' : 'dark'); document.documentElement.dataset.theme = t; } catch (e) {} })();",
        },
      ],
      components: {
        Sidebar: './src/components/Sidebar.astro',
        Header: './src/components/Header.astro',
        SiteTitle: './src/components/SiteTitle.astro',
        MobileMenuToggle: './src/components/MobileMenuToggle.astro',
        PageFrame: './src/components/PageFrame.astro',
        Hero: './src/components/Hero.astro',
        ThemeSelect: './src/components/ThemeSelect.astro',
        LanguageSelect: './src/components/LanguageSelect.astro',
        TwoColumnContent: './src/components/TwoColumnContent.astro',
        PageSidebar: './src/components/PageSidebar.astro',
      },
      plugins: [
        starlightThemeSix({
          navLinks: siteConfig.nav.filter(item => !item.more && (!item.releases || siteConfig.repo.releases.enabled)).map(item => ({ label: { en: item.label, id: item.labelId }, link: item.path })),
          footerText: siteConfig.footerText,
        }),
      ],
      logo: { src: siteConfig.logo.mark, alt: siteConfig.logo.alt },
      customCss: [
        '@fontsource-variable/geist/index.css',
        '@fontsource-variable/geist-mono/index.css',
        './src/styles/custom.css',
        './src/styles/sidebar.css',
        './src/styles/mermaid.css',
        './src/styles/content.css',
        './src/styles/source.css',
        './src/styles/releases.css',
        './src/styles/api-list.css',
      ],
      defaultLocale: 'root',
      locales: siteConfig.locales,
      // Sidebar format: { label, translations: { id }, collapsed, items: [{ slug } or { autogenerate: { directory } }] }.
      // Keep slugs aligned with pages/ and src/site.config.mjs nav paths.
      sidebar: [
        { label: 'Get started', translations: { id: 'Mulai' }, collapsed: true, items: [{ slug: 'get-started' }] },
        { label: 'Features', translations: { id: 'Fitur' }, collapsed: true, items: [{ slug: 'features' }] },
        { label: 'Guides', translations: { id: 'Panduan' }, collapsed: true, items: [{ slug: 'guides' }] },
        { label: 'Reference', translations: { id: 'Referensi' }, collapsed: true, items: [{ slug: 'reference' }] },
        { label: 'Architecture', translations: { id: 'Arsitektur' }, collapsed: true, items: [{ slug: 'architecture' }] },
        { label: 'Product requirements', translations: { id: 'Kebutuhan produk' }, collapsed: true, items: [{ slug: 'prd' }] },
        { label: 'User flows', translations: { id: 'Alur pengguna' }, collapsed: true, items: [{ slug: 'user-flows' }] },
        { label: 'Screenshots', translations: { id: 'Tangkapan layar' }, collapsed: true, items: [{ slug: 'screenshots' }] },
        { label: 'Data model', translations: { id: 'Model data' }, collapsed: true, items: [{ slug: 'data-model' }] },
        { label: 'Startup flow', translations: { id: 'Alur startup' }, collapsed: true, items: [{ slug: 'startup-flow' }] },
        { label: 'Tech stack', translations: { id: 'Stack teknologi' }, collapsed: true, items: [{ slug: 'tech-stack' }] },
        { label: 'Concepts', translations: { id: 'Konsep' }, collapsed: true, items: [{ slug: 'concepts' }] },
        { label: 'Decisions', translations: { id: 'Keputusan' }, collapsed: true, items: [{ slug: 'decisions' }] },
        { label: 'Testing', translations: { id: 'Pengujian' }, collapsed: true, items: [{ slug: 'testing' }] },
        { label: 'Test reference', translations: { id: 'Referensi tes' }, collapsed: true, items: [{ slug: 'test-reference' }] },
        { label: 'Performance', translations: { id: 'Performa' }, collapsed: true, items: [{ slug: 'performance' }] },
        { label: 'Project structure', translations: { id: 'Struktur proyek' }, collapsed: true, items: [{ slug: 'project-structure' }] },
        { label: 'Contributing', translations: { id: 'Kontribusi' }, collapsed: true, items: [{ slug: 'contributing' }] },
        { label: 'Runbook', translations: { id: 'Runbook' }, collapsed: true, items: [{ slug: 'runbook' }] },
      ],
    }),
  ],
});
