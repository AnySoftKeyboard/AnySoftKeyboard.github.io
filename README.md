# AnySoftKeyboard website

[Jekyll](https://jekyllrb.com/) builds the site from HTML, Markdown and CSS. Fonts, icons and photos are local. Pages run without JavaScript.

## Preview

Use the Ruby version in `.ruby-version` and Bundler. On Windows, use RubyInstaller with Devkit.

```sh
bundle install
bundle exec jekyll serve
```

Open [localhost:4000](http://127.0.0.1:4000/). Jekyll rebuilds on save.

- Edit pages in the root, shared HTML in `_layouts` and `_includes`, and styles in `css/site.css`.
- Edit profiles in `_staff_members` and links in `_data`. Put language corrections in `_data/language_overrides.yml` because the Android project replaces `languages.yml`.

## Checks

Node.js 24 is only needed for testing. HTMLProofer also needs libcurl.

```sh
npm ci
npm test
npx playwright install chromium
npm run test:browser
```

GitHub Actions checks pull requests and deploys verified builds from `main`.
