import type { MiddlewareHandler } from 'astro';
import { catalogData, ensureCatalogFresh } from './data/source';

const SKIP_PREFIXES = ['/_astro/', '/images/', '/heroes/', '/brand/', '/media/', '/api/'];

function isSafeRedirectTarget(target: string): boolean {
  if (!target) return false;
  if (target.startsWith('/') && !target.startsWith('//')) return true;
  return target.startsWith('https://') || target.startsWith('http://');
}

function normalizePath(pathname: string): string {
  if (pathname === '/') return '/';
  return pathname.endsWith('/') ? pathname : `${pathname}/`;
}

export const onRequest: MiddlewareHandler = async (context, next) => {
  const { pathname } = context.url;
  const isStaticAsset =
    SKIP_PREFIXES.some((prefix) => pathname.startsWith(prefix)) ||
    pathname === '/favicon.ico' ||
    pathname === '/robots.txt';

  if (context.isPrerendered || isStaticAsset) {
    return next();
  }

  await ensureCatalogFresh();

  const normalized = normalizePath(pathname);
  const redirects = catalogData.redirects ?? [];
  const matched = redirects.find((r) => normalizePath(r.source_path) === normalized);
  if (matched && isSafeRedirectTarget(matched.destination_path) && normalizePath(matched.destination_path) !== normalized) {
    return context.redirect(matched.destination_path, matched.permanent ? 301 : 302);
  }

  const response = await next();
  if (!response.headers.has('Cache-Control')) {
    const ct = response.headers.get('Content-Type') ?? '';
    if (ct.includes('text/html')) {
      response.headers.set('Cache-Control', 'public, max-age=0, must-revalidate');
    } else if (ct.includes('xml')) {
      response.headers.set('Cache-Control', 'public, max-age=60, must-revalidate');
    }
  }
  return response;
};
