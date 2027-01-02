--!strict
-- Memilih misi hari ini. Rumus yang sama dipakai server (menilai) dan client (menampilkan).

local Quests = require(script.Parent.Config.Quests)
local Formula = require(script.Parent.Formula)
local Hash = require(script.Parent.Hash)

export type Entry = { Quest: Quests.Quest, Goal: number, Money: number, Reputation: number }

local QuestBook = {}
QuestBook.PER_DAY = 3

function QuestBook.today(day: number, level: number): { Entry }
	local pool = table.clone(Quests)
	local list: { Entry } = {}
	for turn = 1, math.min(QuestBook.PER_DAY, #pool) do
		local quest = table.remove(pool, 1 + math.floor(Hash.unit(day, turn * 13) * #pool)) :: Quests.Quest
		table.insert(list, {
			Quest = quest,
			-- Target mengikuti level per lima tingkat, jadi naik level di tengah hari jarang mengubahnya
			Goal = math.floor(quest.Goal + quest.Scale * math.floor((level - 1) / 5) * 5),
			Money = Formula.reward(level, quest.Value),
			Reputation = math.floor(6 * quest.Value + 0.5),
		})
	end
	return list
end

return QuestBook
