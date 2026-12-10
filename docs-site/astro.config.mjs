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
        { label: 'Get started', translations: { id: 'Mulai' }, collapsed: true, items: [{ slug: 'overview' }, { slug: 'quickstart' }, { slug: 'get-started' }, { slug: 'features' }, { slug: 'screenshots' }, { slug: 'guides' }] },
        { label: 'Product', translations: { id: 'Produk' }, collapsed: true, items: [{ slug: 'prd' }, { slug: 'user-flows' }, { slug: 'data-model' }, { slug: 'startup-flow' }] },
        { label: 'Architecture', translations: { id: 'Arsitektur' }, collapsed: true, items: [{ slug: 'architecture' }, { slug: 'tech-stack' }, { slug: 'concepts' }, { slug: 'project-structure' }, { slug: 'decisions' }] },
        { label: 'Quality', translations: { id: 'Kualitas' }, collapsed: true, items: [{ slug: 'testing' }, { slug: 'test-reference' }, { slug: 'performance' }] },
        { label: 'Reference', translations: { id: 'Referensi' }, collapsed: true, items: [{ slug: 'reference' }, { slug: 'contributing' }, { slug: 'runbook' }] },
      ],
    }),
  ],
});
