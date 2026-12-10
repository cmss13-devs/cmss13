/*
	ck3_hooks.dm - os ganchos que o mod precisa DENTRO do codebase.

	ck3_remote.dm expoe o contrato; ck3_byond.dm liga a ponte. Falta o unico ponto que
	toca o SEU codigo: o nascimento do mundo e o proc de fala. Este arquivo junta os
	dois num lugar so, para que a instalacao seja "3 includes + 1 linha".

	1) /world/New()  ->  ck3_mod_start()

		/world/New()
			ck3_mod_start()
			..()

	2) proc de fala (o ``say`` do seu fork)  ->  ck3_hook_say(src, message)

		/mob/proc/say(message, bubble_type, ...)
			ck3_hook_say(src, message)
			// ... o resto do seu say continua igual ...

	Nada aqui redefine ``say``/``Hear``/``world/New`` de ninguem: sao procs novos (BYOND
	recusa definicao duplicada). Sem o gancho (2) a ponte funciona, mas ``op=chat`` vem
	sempre vazio: o cerebro nao tem o que ler.

	Quem nasce junto com o mundo: preencha ``ck3_npc_types`` (tag -> typepath do SEU fork).
	Vazio = nenhum NPC; o roster cresce depois por ``op=spawn`` ou por ``ck3_spawn(...)``
	em qualquer ponto do seu codigo.
*/

// ADAPTE: tag -> typepath do mob no SEU codebase. Exemplo:
//
//	/world/New()
//		ck3_npc_types = list("npc1" = "/mob/living/carbon/human")
//		ck3_mod_start()
//		..()
var/list/ck3_npc_types = list()

// Chamado uma vez no /world/New: cria os NPCs e tenta ligar a ponte DLL.
/proc/ck3_mod_start()
	var/made = 0
	for(var/tag in ck3_npc_types)
		if(ck3_spawn(ck3_npc_types[tag], tag))
			made += 1
		else
			world.log << "ck3_mod: nao criei [tag] ([ck3_npc_types[tag]])"
	// Por ultimo, de proposito: sem a ck3_byond.dll o call_ext levanta runtime error e
	// este proc aborta AQUI - os NPCs ja nasceram e o mundo continua. Nesse caso use o
	// modo Topic (``ck3_remote_topic``) em vez da ponte.
	var/bridge = "[ck3_byond_start()]"
	world.log << "ck3_mod: [made] npc(s), ponte [bridge]"
	return "ok=1&npc=[made]&bridge=[bridge]"

// Chamado de dentro do proc de fala do codebase (uma linha por saida de chat).
/proc/ck3_hook_say(atom/movable/M, text, channel)
	if(!M || isnull(text))
		return null
	return ck3_note_chat(M.name, text, channel ? channel : "say", M)
