local currentVersion = GetResourceMetadata(cache.resource, 'version', 0)

if currentVersion then
    currentVersion = currentVersion:match('%d%.%d+%.%d+')
else
    lib.print.error("Unable to determine the current resource version for 'hype_admin'")
end

-- No upstream release check. This fork does not own the repository the base
-- resource polled, so the result was never about this code.
lib.callback.register('hype_admin:getVersion', function()
    return { currentVersion = currentVersion }
end)
