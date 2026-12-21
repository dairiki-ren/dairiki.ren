#!/usr/bin/env bash
#
# Create a new post in _posts/ with the front matter filled in (current date/time)

help() {
  echo "Usage:"
  echo
  echo "   bash tools/new-post.sh [options] <slug>"
  echo
  echo "Options:"
  echo "     -t, --title [TITLE]  Post title (default: the slug)."
  echo "     -h, --help           Print this help information."
  echo
  echo "Example:"
  echo "   bash tools/new-post.sh -t 'My First Post' my-first-post"
}

title=""
slug=""

while (($#)); do
  case $1 in
  -t | --title)
    [ -n "${2:-}" ] || { echo "> Missing value for $1" >&2; exit 1; }
    title="$2"
    shift 2
    ;;
  -h | --help)
    help
    exit 0
    ;;
  -*)
    echo -e "> Unknown option: '$1'\n" >&2
    help
    exit 1
    ;;
  *)
    slug="$1"
    shift
    ;;
  esac
done

if [ -z "$slug" ]; then
  help
  exit 1
fi

cd "$(dirname "$0")/.." || exit 1

file="_posts/$(date +%F)-${slug}.md"

if [ -e "$file" ]; then
  echo "> Already exists: $file" >&2
  exit 1
fi

cat >"$file" <<POST
---
title: ${title:-$slug}
date: $(date '+%F %T %z')
categories: [CATEGORY, SUBCATEGORY]
tags: [TAG]     # TAG names should always be lowercase
---

POST

echo "$file"
