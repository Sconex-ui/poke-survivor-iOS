extends RefCounted
# What's new for this iPhone/iPad fork, shown above the original game's versions (patchnotes.gd).
# FOR EVERY RELEASE: add an entry at the top. "ver" is the version the game will show: the IPA's version, plus the
# number of the Game update run (7.2.6.7). Every text is [Spanish, English]; other languages show English.

const ENTRIES := [
	{
		"ver": "7.2.6.7", "date": "2026-12-25",
		"title": ["Novedades al día", "What's new, up to date"],
		"new": [
			["Esta pantalla muestra ahora todas las versiones para iPhone y iPad y todas las actualizaciones pequeñas.", "This screen now lists every iPhone and iPad version and every small update."],
		],
	},
	{
		"ver": "7.2.6.6", "date": "2026-12-25",
		"title": ["Grietas y hordas más justas", "Fairer rifts and hordes"],
		"changes": [
			["El reloj se detiene durante las peleas en grietas y guaridas Dynamax, así los enemigos de fuera no se hacen más fuertes. Los modos con tiempo, la Torre y el modo de jefes cuentan como antes.", "The clock stops during rift and Dynamax den fights, so enemies outside don't get stronger meanwhile. Timed modes, the Tower and Boss Rush count as before."],
			["Las hordas ya no reciben el extra por multitud: ni vida, ni daño, ni experiencia de más.", "Hordes no longer get the crowd bonus: no extra health, damage or XP."],
			["Los efectos de los movimientos evolucionados se dibujan más rápido.", "Effects of evolved moves draw faster."],
			["El registro de partida anota las grietas y los eventos.", "The run log notes rift fights and events."],
		],
	},
	{
		"ver": "7.2.6.5", "date": "2026-12-25",
		"title": ["Final más fluido y Pesadilla más dura", "Smoother late game, harder Nightmare"],
		"changes": [
			["Los disparos, los enemigos y las imágenes necesitan mucho menos trabajo al final de la partida.", "Shots, enemies and pictures need much less work late in a run."],
			["El robo de vida cura una cantidad limitada por segundo, menor en Difícil y Pesadilla.", "Life steal heals a limited amount per second, less on Hard and Nightmare."],
			["Los objetos aleatorios, esferas, mochis, curas, imanes y bombas tienen un tiempo mínimo entre uno y otro. Los premios de los jefes no cambian.", "Random items, spheres, mochis, heals, magnets and bombs have a minimum time between drops. Boss rewards are unchanged."],
			["Reducción de daño máxima: 72 % en Difícil y 65 % en Pesadilla. En Normal sigue en 80 %.", "Highest damage reduction: 72% on Hard and 65% on Nightmare. Normal stays at 80%."],
			["Difícil y Pesadilla: los últimos jefes aguantan mucho más y los enemigos que dejas atrás vuelven a aparecer delante.", "Hard and Nightmare: late bosses last much longer, and enemies you outrun come back ahead of you."],
		],
	},
	{
		"ver": "7.2.6.4", "date": "2026-12-25",
		"title": ["Registro de partida y gacha ×100 más rápido", "Run log and faster ×100 gacha"],
		"new": [
			["Registro de partida: guarda la velocidad y el equilibrio de tus 3 últimas partidas. El botón para copiarlo está en el resumen de la partida y en Ajustes → Cuenta. No incluye tu nombre.", "Run log: records speed and balance of your last 3 runs. Copy it from the run summary or Settings → Account. It doesn't contain your name."],
		],
		"changes": [
			["Los resultados del gacha ×100 salen ordenados: primero los shiny, luego de legendario a común.", "×100 gacha results are sorted: shinies first, then legendary down to common."],
		],
		"fixes": [
			["Los resultados del gacha ×100 iban muy lentos. Ahora las imágenes están quietas y se cargan poco a poco.", "×100 gacha results were very slow. Pictures now stand still and load a few at a time."],
		],
	},
	{
		"ver": "7.2.6.3", "date": "2026-12-25",
		"title": ["Icono shiny y segundo movimiento inicial", "Shiny icon and second starting move"],
		"new": [
			["Una estrella roja marca cada Pokémon que tienes en versión shiny. Tu compañero lleva ahora una Poké Ball.", "A red star marks every Pokémon you own as a shiny. Your partner now has a Poké Ball."],
			["Con la mejora Repertorio puedes elegir el segundo movimiento inicial en Mejoras.", "With the Repertoire upgrade you can choose your second starting move in Upgrades."],
		],
		"changes": [
			["Los colores shiny están activados de serie. Se cambian en la ficha de cada Pokémon.", "Shiny colors are on by default. You can switch them on each Pokémon's page."],
		],
		"fixes": [
			["El icono shiny ya no aparece en la línea de rareza de los legendarios.", "The shiny icon no longer appears on the rarity line of legendaries."],
		],
	},
	{
		"ver": "7.2.6.2", "date": "2026-12-25",
		"title": ["Filtros de Pokémon", "Pokémon filters"],
		"new": [
			["Botón Filtro en la lista de Pokémon: varias rarezas y tipos a la vez, shiny, aún sin shiny, favoritos, con prestigio, míos o que faltan.", "Filter button in the Pokémon list: several rarities and types at once, shiny, no shiny yet, favorites, prestiged, mine or missing."],
		],
	},
	{
		"ver": "7.2.6.1", "date": "2026-12-25",
		"title": ["Primera actualización de prueba", "First test update"],
		"changes": [
			["Solo una prueba de las actualizaciones pequeñas: una marca en los créditos. Nada cambia en el juego.", "Only a test of small updates: a mark in the credits. Nothing changed in the game."],
		],
	},
	{
		"ver": "7.2.6", "date": "2026-12-25",
		"title": ["Actualizaciones pequeñas dentro del juego", "Small updates inside the game"],
		"new": [
			["El juego se actualiza solo con una descarga pequeña, sin reinstalar. Avisa al abrir el menú; también hay un botón en la página de créditos.", "The game updates itself with a small download, without reinstalling. It tells you when the menu opens; there is also a button on the credits page."],
			["Si una actualización no consigue abrir el menú dos veces seguidas, el juego vuelve a la versión anterior.", "If an update can't open the menu twice in a row, the game goes back to the version before it."],
		],
	},
	{
		"ver": "7.2.5", "date": "2026-12-25",
		"title": ["Códigos secretos, vínculos de 4 y más gachas", "Secret codes, bonds of 4 and more gacha machines"],
		"new": [
			["Códigos: 13 códigos secretos con acertijos. Dan monedas, tickets, huevos y Pokémon shiny, efectos y habilidades y naturalezas que no existen en otro sitio.", "Codes: 13 secret codes with riddles. They give coins, tickets, shiny eggs and Pokémon, effects, and abilities and natures found nowhere else."],
			["Cinco máquinas gacha nuevas: Mundo, Shiny, Leyenda, Novato y Tipo del día.", "Five new gacha machines: World, Shiny, Legend, Newcomer and Daily type."],
			["Los vínculos unen hasta 4 movimientos en un hueco, en vez de 2.", "Bonds join up to 4 moves in one slot, instead of 2."],
			["Cartas, objetos, tienda y mejoras muestran el valor actual y el nuevo, como «Defensa 24% → 30%».", "Cards, items, shop and upgrades show the current and the new value, such as \"Defense 24% → 30%\"."],
		],
		"changes": [
			["El menú Dev está oculto detrás de un código.", "The Dev menu is hidden behind a code."],
			["Cada IPA tiene su propio número de versión.", "Every IPA has its own version number."],
		],
		"fixes": [
			["La tienda de Kecleon fallaba al ofrecer algunos objetos.", "Kecleon's shop broke when it offered some items."],
		],
	},
	{
		"ver": "7.1 iOS 2", "date": "2026-12-24",
		"title": ["Prestigio", "Prestige"],
		"new": [
			["Prestigio: hasta 10 estrellas por Pokémon. Completa sus mejoras y un reto al azar en una partida. Cada estrella da +6% de daño, +12 de vida, +8% de monedas y +4% de experiencia.", "Prestige: up to 10 stars per Pokémon. Max its upgrades and complete a random challenge in a run. Each star gives +6% damage, +12 health, +8% coins and +4% XP."],
			["18 retos distintos, más difíciles con cada estrella.", "18 different challenges that get harder with each star."],
			["Menú Dev en la pantalla de inicio: monedas, tickets, niveles, prestigio y desbloqueos.", "Dev menu on the home screen: coins, tickets, levels, prestige and unlocks."],
		],
		"changes": [
			["La lista de Pokémon es continua, sin páginas.", "The Pokémon list is one continuous scroll instead of pages."],
		],
		"fixes": [
			["Tras una tirada ×100 no se podía pulsar Aceptar.", "Accept was out of reach after a ×100 pull."],
			["El botón Volver no funcionaba en Mochila y vestidor.", "The Back button didn't work in Backpack & Wardrobe."],
		],
	},
	{
		"ver": "7.1 iOS 1", "date": "2026-12-24",
		"title": ["Primera versión para iPhone y iPad", "First version for iPhone and iPad"],
		"new": [
			["Esquive: botón en pantalla con 3 segundos de recarga.", "Dodge dash: an on-screen button with a 3-second cooldown."],
			["Continuar partida: al salir de la app, la partida se pausa y se guarda.", "Continue run: leaving the app pauses and saves the run."],
			["Ajuste de imágenes por segundo: Batería (30), 60 o Máximo (hasta 120).", "Frame rate setting: Battery (30), 60 or Max (up to 120)."],
			["Vibración más suave o más fuerte según lo que pasa (los iPad no vibran).", "Vibration that is lighter or stronger depending on the event (iPads have none)."],
			["Menú Dev durante la partida.", "Dev menu during a run."],
		],
		"fixes": [
			["Al subir de nivel siempre hay cartas para elegir.", "Leveling up always offers cards to choose from."],
			["El resumen de la pausa ya no queda debajo del notch.", "The pause summary no longer sits under the notch."],
		],
	},
]
