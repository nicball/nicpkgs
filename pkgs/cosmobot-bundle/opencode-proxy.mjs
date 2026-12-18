#!/usr/bin/env node
// Minimal HTTP reverse proxy for the OpenCode Go OpenAI-compatible endpoint.
// Injects the required x-opencode-session routing header.
import http from 'node:http'
import https from 'node:https'

const upstreamBase = new URL(
  process.env.OPENCODE_UPSTREAM ??
    'https://opencode.ai/inference/go/openai/v1',
)
const host = process.env.HOST ?? '127.0.0.1'
const port = Number(process.env.PORT ?? 9000)
const session = process.env.OPENCODE_SESSION ?? 'cosmobot'
const basePath = upstreamBase.pathname.replace(/\/+$/, '')

const server = http.createServer((req, res) => {
  const incomingUrl = new URL(req.url ?? '/', 'http://localhost')
  const target = new URL(upstreamBase.origin)
  target.pathname = basePath + incomingUrl.pathname
  target.search = incomingUrl.search

  const headers = {
    ...req.headers,
    host: upstreamBase.host,
    'x-opencode-session': session,
  }

  const upstream = https.request(
    target,
    { method: req.method, headers },
    (upRes) => {
      res.writeHead(upRes.statusCode ?? 502, upRes.headers)
      upRes.pipe(res)
    },
  )

  upstream.on('error', (err) => {
    if (!res.headersSent) {
      res.writeHead(502, { 'content-type': 'text/plain; charset=utf-8' })
    }
    res.end(`opencode proxy error: ${err.message}\n`)
  })

  req.on('aborted', () => upstream.destroy())
  req.pipe(upstream)
})

server.listen(port, host, () => {
  console.log(`opencode proxy listening on http://${host}:${port}`)
})
