---
title: その他の攻撃
description: SQLインジェクション、IDOR、MySQL、Stored XSS、スキャン
---

# その他に確認した攻撃

ファイルアップロードだけを調べても、サーバ上の活動は説明しきれない。
MySQLへの直接接続、SQLインジェクション、IDOR、Stored XSS、CSRF、スキャンの記録も残っていた。

## MySQLへの不正接続

MySQLの3306/TCPへ外部から直接接続できる状態だった。
`mysql.user`のデータファイルでは、`root@%`を含む3つのrootレコードのパスワード欄が空だった。
一般クエリログには、`192.168.11.100`、`192.168.11.143`、`192.168.11.204`からrootアカウントへの接続成功と後続クエリが記録されている。

一般クエリログには、Webアプリを経由せずに次の情報を要求したクエリが残っていた。

- DB名、テーブル名、カラム名の列挙
- `webmix3`内のユーザー、フレンド、メッセージ、日記の参照
- MySQLユーザーとパスワードハッシュの参照
- `LOAD_FILE()`による`/etc/passwd`やPHPソースの読み取り

`LOAD_FILE()`の対象には、`/etc/hosts`、`/etc/passwd`、`/etc/issue`、`/etc/group`、`/etc/redhat-release`、Apache設定が含まれていた。
Webアプリでは、`index.php`、`login.php`、`libs.php`、利用者、日記、メッセージに関係するPHPソースが順に要求されていた。

```sql title="/var/log/mysql-general-query.logからの抜粋"
180921 14:41:12  select load_file('/etc/passwd')
180921 14:41:32  select load_file('/etc/shadow')
180921 14:43:32  select load_file('/var/www/html/webmix3/index.php')
180921 14:44:30  select load_file('/var/www/html/webmix3/login.php')
```

`/etc/shadow`は所有者がroot、権限が`000`で、MySQLはmysqlユーザーとして動作していた。
そのため、`LOAD_FILE('/etc/shadow')`は読み取りの試行として扱い、成功したとは判断しない。

## SQLインジェクション

`readdiary.php`は、GETパラメータの`id`を安全に処理せず、日記を取得するSQL文へ渡していた。
`192.168.11.122`からは、sqlmapのUser-Agent、`UNION`、`information_schema`を含むリクエストが送られている。

```text title="Apacheアクセスログからの抜粋"
19/Sep/2018 17:42:56  GET /readdiary.php?id=35
User-Agent: sqlmap/1.2.9#stable (http://sqlmap.org)

19/Sep/2018 17:42:57  GET /readdiary.php?id=35&...UNION ALL SELECT...information_schema.tables...
User-Agent: sqlmap/1.2.9#stable (http://sqlmap.org)
```

`192.168.11.207`からは、別の箇所である`userlist.php?name=`に対してシングルクォートやワイルドカードを使った手動の試行があり、一部はHTTP 500になっていた。
`.122`による`readdiary.php?id=`へのsqlmap攻撃とは分けて扱う。

`.122`のsqlmapは、DB名とテーブル構造の列挙で終わっていない。
`webmix3.messages`、`webmix3.friends`、`webmix3.users`、`webmix3.diaries`のレコードを順に取得していた。
利用者のパスワードハッシュ、メッセージ、フレンド関係、下書きと非公開を含む日記が漏洩範囲に含まれる。

## IDORによる利用者情報の取得

`user.php`は、GETパラメータの`id`で指定された利用者情報をJSONで返していた。
レスポンスには、名前、ログインID、性別、誕生日、フレンド関係が含まれる。
誕生日はフレンド以外には非公開の情報だったが、返却前に関係を確認していなかった。

`192.168.11.122`は2018年9月19日17時20分04秒から17時22分51秒まで、`python-requests/2.18.4`を使って`id=0`から`id=100`まで順番にアクセスしていた。
存在する利用者のレスポンスはHTTP 200となり、フレンド以外には非公開の誕生日を含む利用者情報が取得された。

```text title="Apacheアクセスログからの抜粋"
19/Sep/2018 17:20:04  GET /user.php?id=0    302  python-requests/2.18.4
19/Sep/2018 17:20:06  GET /user.php?id=1    200  python-requests/2.18.4
19/Sep/2018 17:20:06  GET /user.php?id=2    200  python-requests/2.18.4
19/Sep/2018 17:22:51  GET /user.php?id=100  302  python-requests/2.18.4
```

この攻撃はSQL文を操作するものではない。
URLのIDを変更するだけで、本来は閲覧できない他人の情報へ到達できる認可不備である。

## Stored XSSとCSRF

攻撃者は`writediary.php`の`id`へ他人の日記IDを指定し、2018年9月26日14時10分44秒に日記`id=44`を上書きした。
この処理は、指定された日記の所有者を確認せずに内容を保存していた。

上書きされた日記にはJavaScriptがあり、閲覧者のブラウザで実行されていた。
保存されたコードは`XMLHttpRequest`を使い、閲覧者のログイン状態で`writediary.php`へ同じ内容をPOSTする。
MySQLログには、複数の利用者から同じ題名と本文の日記がINSERTされた記録が残っていた。

日記本文には、銀行サイトを装ったフィッシングサイトへのリンクも含まれていた。
ログから確認できるのは、利用者が不正な日記を閲覧し、そのブラウザから同じ日記が投稿されたところまでである。

`192.168.11.201`、`192.168.11.205`、`192.168.11.206`は、攻撃用の日記を表示した後に同じ内容を投稿していた。
閲覧後のPOST内容は、保存されたJavaScriptが生成するリクエストと一致していた。

## phpinfoによる情報漏洩

2018年9月19日13時47分、`192.168.11.100`から`/phpinfo.php`へのリクエストがあり、HTTP 200と約82KBのレスポンスを返していた。
VM上にも`phpinfo()`を実行する19バイトのファイルが残っている。
PHPのバージョン、拡張機能、環境変数、サーバ設定を外部から参照できる状態だった。

```text title="Apacheアクセスログからの抜粋"
19/Sep/2018 13:47:20  GET /phpinfo.php?...  200  82814  Nikto/2.1.6
19/Sep/2018 13:49:07  GET /phpinfo.php      200  82256  Nikto/2.1.6
```

## スキャン

`192.168.11.100`からNmapを示すSSH接続文字列と、NiktoのUser-Agentを使用した多数のHTTPリクエストを確認した。
CGI、管理画面、既知の脆弱性などが調査されていた。
多くはHTTP 404だったが、`phpinfo.php`はHTTP 200となり、情報漏洩が成立していた。

スキャンは、公開サービスと既知の問題を探した記録である。
