import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

export default defineConfig({
  site: 'https://mbsd-incident-report.ojoxux.workers.dev',
  integrations: [
    starlight({
      title: 'MBSD SNS インシデント調査',
      description: 'MBSD Cybersecurity Challenges 2018 調査報告',
      defaultLocale: 'root',
      locales: {
        root: { label: '日本語', lang: 'ja' },
      },
      favicon: '/favicon.svg',
      customCss: ['./src/styles/custom.css'],
      expressiveCode: {
        themes: ['github-light'],
        useStarlightDarkModeSwitch: false,
        styleOverrides: {
          borderColor: '#d0d7de',
          borderRadius: '3px',
          codeFontSize: '0.875rem',
          codeLineHeight: '1.6',
          frames: {
            editorBackground: '#f6f8fa',
            editorActiveTabBackground: '#f6f8fa',
            terminalBackground: '#f6f8fa',
          },
        },
      },
      lastUpdated: false,
      pagefind: true,
      sidebar: [
        {
          label: '調査報告',
          items: [
            { label: '結論', slug: 'index' },
            { label: '調査概要', slug: 'investigation' },
            { label: '被害範囲', slug: 'impact' },
            { label: '攻撃タイムライン', slug: 'timeline' },
          ],
        },
        {
          label: '攻撃経路',
          items: [
            { label: 'ファイルアップロード', slug: 'attacks/upload' },
            { label: 'Webシェル', slug: 'attacks/webshell' },
            { label: 'root権限の奪取', slug: 'attacks/privilege-escalation' },
            { label: '永続化', slug: 'attacks/persistence' },
            { label: '情報窃取と改ざん', slug: 'attacks/data-theft' },
            { label: 'その他の攻撃', slug: 'attacks/other-attacks' },
          ],
        },
        {
          label: '評価と対応',
          items: [
            { label: '被害が拡大した原因', slug: 'causes' },
            { label: '推奨対応', slug: 'remediation' },
          ],
        },
      ],
    }),
  ],
});
