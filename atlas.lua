local Atlas = {}

function Atlas.visible(sections, boundary, compare, after)
    local nodes = {}
    if not boundary then return nodes end
    for _, section in ipairs(sections) do
        local order = compare(section.finish, boundary)
        local in_range = not after or compare(after, section.finish) == 1
        if in_range and (order == 0 or order == 1) then
            for _, fact in ipairs(section.facts) do
                local node = nodes[fact.name] or { kind = fact.kind, history = {}, links = {} }
                nodes[fact.name] = node
                table.insert(node.history, { text = fact.note, evidence = fact.evidence, source = section.start })
                if fact.target and fact.target ~= "" then
                    local other = nodes[fact.target] or { kind = fact.target_kind, history = {}, links = {} }
                    nodes[fact.target] = other
                    node.links[fact.target] = fact.relation
                    other.links[fact.name] = fact.inverse
                end
            end
        end
    end
    return nodes
end

return Atlas
