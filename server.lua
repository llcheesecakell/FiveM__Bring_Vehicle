-- Optional server-side logging
RegisterCommand('bring', function(source, args, rawCommand)
    local src = source
    local playerName = GetPlayerName(src)
    print('Player ' .. playerName .. ' used /bring command')
end, false)