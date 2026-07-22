# MBSD Cybersecurity Challenges 2018調査レポート

## 起動

```sh
nix develop
pnpm install   # 初回だけ
pnpm dev
```

## ビルド・チェック

```sh
pnpm check
pnpm build
```

## デプロイ

```sh
wrangler login   # 必要なら
pnpm run deploy
```

## Nix

```sh
nix build
nix run
```
