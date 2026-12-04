<!-- REACTJS STARTER PACKAGES + SHADCN UI CONFIG + LARAVEL REVERB -->

React starter packages:

npm i @reduxjs/toolkit axios date-fns react-icons react-redux react-router-dom uuid --save

npm install react-hook-form zod @hookform/resolvers --save

use `date-fns` instead of `dayjs`

---

for tanstack:

npm i @tanstack/react-query --save
npm i @tanstack/react-query-devtools --save-dev

---

Post tailwind.css and shadcn ui install:

npx shadcn@latest add alert-dialog avatar badge breadcrumb button card checkbox collapsible dialog dropdown-menu hover-card input label pagination popover radio-group scroll-area select separator sidebar skeleton sonner switch table textarea tooltip input-group spinner field

npm install laravel-echo pusher-js

---

Laravel reverb:

php artisan install:broadcasting --reverb
composer require pusher/pusher-php-server

Add the following to .env:

BROADCAST_CONNECTION=reverb

REVERB_APP_ID=Gup3LRpmz5VmehOTQsRd <!-- any string -->
REVERB_APP_KEY=cUpNkYuzQAmXWXqIlg5n <!-- any string -->
REVERB_APP_SECRET=J5deN3Hz4qvMdcgXfJng <!-- any string -->

REVERB_HOST=127.0.0.1
REVERB_PORT=8080
REVERB_SCHEME=http

---
