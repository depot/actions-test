import cache from "@actions/cache"

const [mode, path, key] = process.argv.slice(2)
process.env.ACTIONS_RUNTIME_TOKEN ||= "unused"
delete process.env.ACTIONS_CACHE_SERVICE_V2

if (mode === "save") {
  const id = await cache.saveCache([path], key)
  if (id === -1) throw new Error("v1 save failed")
  console.log(`v1 save ok: cache id ${id}`)
} else {
  const hit = await cache.restoreCache([path], key)
  if (hit !== key) throw new Error(`v1 restore missed: ${hit}`)
  console.log(`v1 restore ok: ${hit}`)
}
