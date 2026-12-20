import Foundation

struct AdventStory: Identifiable {
    let day: Int
    let title: String
    let text: String
    var id: Int { day }
}

let adventStories: [AdventStory] = [
    AdventStory(day: 1, title: "The First Flake", text: """
On the first morning of December, a single snowflake drifted down onto Elsie's windowsill — the very first of the season.

"You're early," she whispered, pressing her nose to the glass.

The flake, of course, could not answer. But it glittered in the grey light like it had been sent as an invitation. Elsie pulled on her red boots before breakfast and followed the flakes that came after it — across the garden, over the wall, down the lane — until she stood at the edge of the pine wood where the snow lay thick and unwritten.

She understood, then, what the first flake had come to say: *winter begins when you walk out to meet it.*

So she did. And by the time she came home for cocoa, the whole world had turned white behind her.
"""),
    AdventStory(day: 2, title: "The Baker's Extra Loaf", text: """
Old Marius the baker always made one loaf more than he could sell.

"Habit," he'd say, sliding it onto the shelf by the door. "Bread likes company."

Every evening of December, someone would take that loaf — the postman on his late route, the widow from the hill, once a boy who left sixpence and a drawing of a dog under the door. Marius never asked who. That was the rule of the extra loaf: it belonged to whoever needed it.

On the second of December he found the loaf untouched, and beside it a small paper star, folded from a page of sheet music.

All month the stars kept appearing, one a night, even when the loaf was taken. On Christmas Eve he counted twenty-four, strung them on twine, and hung them above his ovens.

They turned slowly in the warm air, and Marius swore he could hear them humming.
"""),
    AdventStory(day: 3, title: "Mitts", text: """
The cat at No. 9 was called Mitts because he was born with white paws and a bad attitude.

Every December, Mitts waged war on the Christmas tree. He climbed it, batted it, slept in its lowest branches like a furry ornament nobody had ordered. The family tried sprays, tin foil, a stern lecture. Nothing worked.

This year, rather than fight him, they simply gave up and decorated around him. Wooden ornaments on the lower half. Glass ones above the Mitts line. The tree looked slightly strange, but peaceful.

On the third of December, visitors came to the door and stood admiring the tree, where Mitts sat blinking among the wooden bells.

"What a clever idea," they said. "A cat ornament."

Mitts, who had planned to be furious about the wooden ornaments, found instead that he was oddly proud. He had not lost the war. He had been *promoted* — to decoration, the highest honor a cat can hold.
"""),
    AdventStory(day: 4, title: "The Lighthouse Carol", text: """
The lighthouse keeper on the point lived alone, but never quietly. Every evening in December he climbed the spiral stair with his accordion and played carols to the sea.

Nobody could hear him — that was what people said in the village, anyway, and it was almost true. The wind took the music and scattered it over the water.

But on the night of the fourth, a fishing boat came in late through the dark, and the young man at the tiller told his crew he had followed a sound — a thin, wheezy, wonderful sound that cut through the fog where the light could not.

They did not believe him. But they had followed it too, all of them, without saying so.

After that, whenever the old man played, a few boats would linger in the bay a little longer than they needed to, lamps swinging, just close enough to catch the carols the wind was throwing away.
"""),
    AdventStory(day: 5, title: "The Wrong Tree", text: """
Father brought home the wrong tree. Everyone agreed on that.

It was too thin on one side, too bushy on the other, and it leaned like it was listening to a secret. The lot had thrown it in for free because no one else would take it.

"We'll fix it with ornaments," Mother said, and they did — piling every bauble they owned onto its crooked branches until it looked less like a tree and more like a jewel mine that had learned to stand upright.

Visitors kept arriving to see it. The neighbors. The neighbors' cousins. Someone knocked asking if it was "the famous tree from the lane."

The family never admitted it had been free, or wrong. Because standing in front of it on the fifth night of December, drinking cocoa and looking at the glittering, lopsided thing, they all privately thought the same thought:

*It is the only tree that has ever been exactly right.*
"""),
    AdventStory(day: 6, title: "Saint Nicholas' Shoes", text: """
On the night before the sixth of December, the children of the lane set their shoes out on the doorstep, as their grandmother had taught them.

Jana set out her best boots and polished them first. Tomas set out one shoe, then, thinking harder, added his brother's too. Little Karel, who had no good shoes to spare, set out a slipper and a hopeful face.

In the morning: clementines in every shoe, a sugared biscuit wrapped in foil, and a walnut for each child — plus one extra walnut in Karel's slipper, with a note in spidery writing: *for polishing none, but hoping anyway.*

The children compared nuts and fruit and agreed it was magic. Only the grandmother, stirring the morning porridge, smiled a particular smile and said nothing at all.

Which is how the tradition survived another year: a little mystery, a little fruit, and an old woman who had once been a girl who found a walnut in a shoe.
"""),
    AdventStory(day: 7, title: "The Snow Globe Maker", text: """
In a shop no bigger than a cupboard, a woman named Olive made snow globes. Not the souvenir kind — real ones, she insisted. Each glass dome held a tiny world: a cottage, a skater on a pond, a dog asleep by a fire.

A boy came in on the seventh of December with his saved coins and asked for one with a house that looked like his — the tall thin one with the green door.

Olive studied him. "What happens in the house?"

"Supper," he said. "And my grandfather sleeps in the chair and pretends he wasn't."

She worked all night. When he came back, the globe held a green-doored house, lit golden inside, and if you looked very closely, a tiny man asleep in a tiny chair, and a tiny boy watching snow that never landed on him, because inside the globe, it only snowed gently, forever.

"Is it real?" the boy whispered.

"It's the realest thing I make," said Olive.
"""),
    AdventStory(day: 8, title: "The Carol That Got Lost", text: """
A carol set out across the city on the eighth of December and promptly got lost.

It began in a church choir — a new one, nervous, only three rehearsals old — then leapt to a boy whistling it on the tram, who gave it wrong to a girl humming it in a bakery queue, who passed it on sideways to a man in a lift who remembered it from his childhood but with different words.

By evening the carol had been through eleven neighborhoods. It had been a lullaby, a tavern tune, a rhythm for kneading dough. Nothing of the original remained except the last four notes of the chorus, which everyone kept, because they sounded like a door opening.

The choir director heard it on the radio that night — a jazz version — and laughed until she cried.

"A song isn't lost," she told the choir the next day, "as long as someone, somewhere, is still carrying the door-opening part."
"""),
    AdventStory(day: 9, title: "The Reindeer Who Stayed", text: """
Every year, the same reindeer appeared in the field behind the schoolhouse, and every year the children named him. This year they called him Biscuit.

Where he came from, nobody knew. He arrived with the first deep frost and left on New Year's Day, exactly, as if keeping a contract. Farmers said he wasn't any of theirs. The zoo said he wasn't theirs either, and please stop asking.

On the ninth of December, the schoolchildren decided to settle it. They left a trail of oats and lichen leading to a hiding place behind the wall, then waited, breathless, to follow him home at dusk.

Biscuit ate every oat. Then he walked to the wall, looked directly at the smallest child, and lay down.

He did not go home. He *was* home, his eyes seemed to say, for these few weeks, in this field, with these children. Some mysteries, he demonstrated by falling asleep, are not meant to be followed. They are meant to be visited.
"""),
    AdventStory(day: 10, title: "The Bridge of Candles", text: """
The river split the town in two, and on the tenth of December they lit the bridge.

It was an old tradition with a new rule: anyone could bring a candle and leave it along the stone rail, no questions asked. By dusk the bridge glowed from bank to bank, a seam of small flames stitching the town together.

This year a girl came carrying two candles. She lit one and set it down. She lit the second and set it down a little apart, and stood beside it a long while.

An old man crossing home asked her, gently, who the second candle was for.

"Someone who isn't here," she said.

He nodded, and instead of saying anything more, he went home and brought back a candle of his own, and set it beside hers. By midnight there were nearly two dozen candles in that little cluster — each one lit by a stranger who understood that "someone who isn't here" is reason enough.
"""),
    AdventStory(day: 11, title: "The Advent Engineer", text: """
Petra was nine and had decided the problem with December was the suspense. So she engineered a solution.

Using string, pulleys, an alarm clock, and most of her mother's sewing basket, she rigged a device in the hallway. At exactly 7 a.m., it would ring a bell, drop a chocolate coin down a brass tube, and — the master stroke — swing a small wooden arrow to point at the day's date.

Her parents pretended to be asleep through the noise, which was considerable.

On the eleventh morning the machine jammed. The chocolate coin got stuck in the tube. The arrow swung and pointed at the cat. Petra stared at it, then burst out laughing, then woke the whole house laughing.

They fixed it together before breakfast — father holding the tube, mother unbending the paperclip, the cat supervising.

"Better?" asked Petra.

"Much," said her mother. "Now it takes all of us to run it. That's the correct design."
"""),
    AdventStory(day: 12, title: "The Halfway Snow", text: """
It snowed on the twelfth, halfway to Christmas, and the town treated it like a holiday nobody had declared.

Schools stayed open but nobody minded; every lesson drifted toward the windows. Shops put signs on their doors — *gone to throw snowballs, back soon* — and one by one they were, in fact, gone to throw snowballs. The bank manager was hit twice and took it with dignity.

An old couple walked the length of the high street holding hands, and where they passed, people made way without being asked, the way you step aside for something slow and important.

By evening the snow had turned the world back into a page awaiting a letter, and every house wrote on it with its lights.

No one called it a festival. But the town, which kept no record of ordinary days, would remember it for years as the day it snowed and everyone, for once, agreed on what to do.
"""),
    AdventStory(day: 13, title: "Lucia", text: """
Before dawn on the thirteenth, Ingrid rose and dressed in white, and her mother braided the candle crown into place.

She carried the tray — saffron buns, ginger thins, coffee for her father — up the stairs while the house was still dark, singing the old song in a voice still soft with sleep. Her little brother padded behind her in his star-boy hat, holding the tray's edge like a sailor holds the rail.

In the window of the house across the street, a new family stood watching — arrived in autumn, from somewhere warm, still surprised by the dark northern mornings. Ingrid saw them and sang louder.

After breakfast her mother sent a plate of saffron buns across the street with a note: *Welcome to the darkest part of the year. It gets brighter from here.*

The new family ate the buns standing by the window, and the mother said they tasted like sunlight that had been saved up, which is exactly what saffron buns are.
"""),
    AdventStory(day: 14, title: "The Toymaker's Apprentice", text: """
The toymaker was famous and grumpy, and his apprentice, Kit, had lasted longer than any of the others — eleven months.

"You paint eyes wrong," the toymaker said, watching her work on a wooden fox. "Too kind. Nobody wants kind eyes."

But the orders kept coming back with letters. *The fox with the kind eyes is my daughter's favorite.* *Please, the kind eyes again.*

On the fourteenth of December, a letter arrived addressed not to the shop but to Kit: *I heard you paint the eyes. Would you paint a pair of eyes that look like my brother, who is far away? It can be any animal. He is kind and missed.*

Kit painted all night: a bear with warm, familiar eyes.

The toymaker found it at dawn and stood looking a long time. Then he picked up his own brush — stiff with disuse — and painted one small wooden bird with kind eyes, and left it on her bench, unsigned.

Apprenticeships, it turns out, work both ways.
"""),
    AdventStory(day: 15, title: "The Night Train North", text: """
The night train north ran only in December, one carriage long, and nobody could quite explain its timetable.

On the fifteenth, a young woman boarded with a suitcase and a case of nerves — going home after three years, three years of letters that had slowly stopped saying what they meant.

The conductor was old and took no tickets. "Hot drinks in the last carriage," he said, which was also the first carriage, and the only one.

At midnight she woke to find the train stopped at a tiny station that wasn't on any map, where an old man stood on the platform holding a sign with her name on it, spelled wrong, in the handwriting of her father.

She stepped off laughing and crying, and the train sighed and rolled on north without her, carrying its other passengers to whatever reunions they had quietly boarded for.

The station has never been found again. But the coffee stand in that town does its best business in December, pouring for people who say they've seen it.
"""),
    AdventStory(day: 16, title: "The Bell Tower Keeper", text: """
The town's bell tower had a keeper named Ansel, and the tower had a secret: its smallest bell had been silent for fifty years, ever since the old keeper died, because Ansel believed it was tuned to grief and should not be rung.

On the sixteenth, a girl climbed the tower to bring Ansel his lunch — she'd taken over from her brother, who'd taken over from his friend, the town's quiet arrangement.

"Why is that one dusty?" she asked, pointing to the little bell.

Ansel told her.

She considered this the way children consider things — completely. "Maybe it's not tuned to grief," she said. "Maybe it's just tuned to *him*, and it's waiting."

Ansel looked at the bell for a long time. Then he rang it — once — and the note was not grief at all. It was small and clear and went straight through the town like a voice calling someone in for supper.

The little bell rings every day now. It is everyone's favorite.
"""),
    AdventStory(day: 17, title: "The Ornament from Before", text: """
In the back of the ornament box, wrapped in newspaper from 1962, was a glass fish.

Nobody in the family could explain it. Grandmother's tree had angels; great-grandmother's had apples. But the fish had been handed down regardless, wrapped and rewrapped, with an instruction that traveled with it: *it goes on last.*

On the seventeenth, while decorating, young Eli asked, "Why a fish?"

His great-aunt told him what she knew. During the war, when there was nothing for a tree, a fisherman carved ornaments out of whatever washed up — wood, cork, once a piece of green sea glass he drilled and hung like a jewel. The last surviving ornament, when times got better and glass came back, was this: a fish, made in the shape of a sea-glass shard, so that the tree would never forget the year it was decorated by the tide.

"That's why it goes on last," she said, hanging it high. "Because the last thing you add is the story."
"""),
    AdventStory(day: 18, title: "The Carol Singers' Bet", text: """
The two carol-singing groups of the town had a rivalry going back decades, settled each year on the eighteenth of December: both groups sang at the market square, and the crowd's applause decided the winner.

This year the juniors had a secret weapon — a boy with a voice like a bell. The seniors had a secret weapon too: an old woman who had sung every year since 1949 and had never once been outsung.

The snow was falling. The square was packed. The juniors sang first and the boy was magnificent — the crowd went silent with admiration.

Then the seniors stepped up, and the old woman raised her hand to begin — and instead of singing a solo, she beckoned the boy forward and gave *him* the first verse, singing harmony beneath his bell-voice, weaving the two choirs into one song.

The crowd's applause was so loud it woke the dogs of the entire parish.

Officially, the judges declared it a tie. Unofficially, everyone knew the rivalry had finally been won — by the choir that figured out it wasn't one.
"""),
    AdventStory(day: 19, title: "The Postman's Last Route", text: """
On the nineteenth, the postman Hans made his last Christmas route before retiring — forty-one years of letters, parcels, and knowing exactly which dogs were all bark.

He had walked it a hundred thousand times, but today every door had something waiting. A thermos of cocoa from the widows on the corner. A hand-drawn map of his route from the schoolchildren, with his portrait marked as a landmark. Mittens from the knitters' circle, knitted from yarn the color of his old van.

At the last house on the lane — the one where he'd started as a nervous boy in 1961 — the door was open and the whole street was inside, standing in someone's front room, shouting surprise.

They had pooled their money and bought him the thing he'd always joked about: a bench by the river, with a plaque. It read: *Hans sat here. He delivered everything on time, including the wishes.*

He retires to the bench every December now, and children still post their letters to Santa through him — the town's most reliable mailbox.
"""),
    AdventStory(day: 20, title: "The Kitchen at Midnight", text: """
The night before the solstice, the house woke at midnight to a smell that shouldn't have been there — cinnamon, oranges, something baking.

They came down one by one, blinking, to find the kitchen lit gold and grandmother standing at the counter in her nightgown, sleeves rolled, up to her wrists in dough.

"I couldn't sleep," she said. "The dough wanted making."

No one asked how she knew it was the solstice, or how she'd measured everything in the dark. They just pulled up stools — mother, father, the children, the dog under the table with his chin on a slipper — and the kitchen filled with the work of six hands that hadn't meant to be awake.

By two in the morning there were rows of stars and moons on the cooling racks, and the family had talked about things that never come up in daylight: grandfather's laugh, the year the boat almost tipped, what the new baby due in March should be named.

The cookies were eaten by Christmas. But the midnight kitchen is still going, in a way — the children say they'll do it every year, and they will.
"""),
    AdventStory(day: 21, title: "The Shortest Day", text: """
On the shortest day of the year, the village did what it had always done: nothing, together.

The shops closed at noon. Lunches were long and involved bread. At three o'clock, when the sun had already given up, everyone carried chairs into the square — this was the tradition, the sitting in the dark together — and somebody lit the brazier, and somebody else passed around a flask, and the old people told the young people about the shortest days they remembered.

The year the snow was higher than the doors. The year the baby was born at dusk and named Lucy, for the light. The year the soldiers came home two days before Christmas, walking the last mile because the train couldn't get through.

"Why do we do this?" a visiting student asked.

"Because on the shortest day," an old woman said, handing him a paper cup of something warm, "you can either sit in the dark alone, or you can sit in the dark together. The day is the same length either way. That's the whole wisdom of the village. You've got it now."
"""),
    AdventStory(day: 22, title: "The Gingerbread Escape", text: """
Every year mother baked a gingerbread house, and every year it sat on the sideboard until Christmas Eve — the rule, strictly enforced, being *admire only*.

This year, the children swore on the twenty-second, something was different. A gumdrop was missing. Then a corner of the roof. Then — unmistakably — a whole gingerbread man, gone from where he stood guarding the front path.

They set a trap: flour sprinkled on the sideboard, a string of bells, a stakeout roster.

They caught the culprit at midnight: grandfather, in his dressing gown, holding the gingerbread man and looking utterly unrepentant.

"The rule is admire only," he said, sitting down beside them and breaking the gingerbread man in three, sharing it out. "But I helped your grandmother build the first one of these houses before your mother was born. And she always said —" he handed each child a piece "— a rule that keeps you from eating gingerbread with your grandchildren is a rule that needs... revision."

The house now gets eaten every year on the twenty-second, together, after midnight. Grandmother, who knew all along, takes the roof.
"""),
    AdventStory(day: 23, title: "The Eve Before the Eve", text: """
The twenty-third has always been the busiest day — the wrapping, the cleaning, the last-minute everything — and in the Hennessy house it was known as the Eve Before the Eve, and it ran on adrenaline and tape.

This year it ran differently, because this year grandmother had fallen and couldn't travel, and the Christmas that was supposed to happen at her farmhouse was happening, quickly, in their small apartment instead.

Cousins arrived who'd never visited. The turkey barely fit the oven. The tree was the potted rosemary from the windowsill, decorated with whatever they could find — it looked, frankly, astonishing, like a Christmas tree designed by a very elegant witch.

And on the video call, grandmother directed operations from her armchair: "The pudding goes bottom shelf, you always overbake it, and somebody sing — nobody's singing, I can tell."

They sang. The Eve Before the Eve became the eve everyone refers to as the best one, the improvised one, the year they learned that Christmas isn't the place you gather. It's the gathering.
"""),
    AdventStory(day: 24, title: "Christmas Eve", text: """
On the twenty-fourth, everything that had been waiting, arrived.

The snow came properly in the afternoon, thick and unhurried. The last doors of the calendar opened. Somewhere a church bell practiced for midnight. In every house the final things were done — the last bow curled, the last candle placed, the last potato peeled — and then, all at once, there was nothing left to do but wait, which is the work of Christmas Eve.

In one house, a small girl sat by the window with a stocking in her lap and asked her grandfather the question everyone asks once: "Is it true about Santa?"

Her grandfather looked out at the snow for a long moment. Then he said, "Here's what I know. Every year, all over the world, on this one night, people do secret kind things for people they love, and let someone else get the credit." He tucked the stocking under her chin like a blanket. "So. Is it true? It's the truest thing we do."

She slept. The house slept. The snow kept its appointment.

And every stocking in the world got a little heavier in the dark.
"""),
    AdventStory(day: 25, title: "Christmas Day", text: """
Christmas morning came quietly, the way the best things do.

The snow had stopped. The light was the pale gold kind that only exists on this one morning, and the town woke to it slowly — bells, then footsteps, then the smell of coffee and oranges and pine.

In houses everywhere, the same small miracles were underway: a boy reading his new book under the tree, unwilling to go to breakfast; a grandmother holding the newest grandchild, counting tiny fingers; two old friends meeting on the lane in hats the other had knitted; a phone ringing in a far-off house with a voice everyone had been waiting to hear.

The stories of December had all led here — the baker's loaf and the lighthouse carol, the crooked tree and the glass fish, the bell that learned to ring again — and on this day they all made sense, because every single one of them had been about the same thing:

*People, in the dark of the year, deciding to be warm.*

Merry Christmas. The calendar sleeps now — but it will wake again next December, when the first flake falls, with new doors to open.
"""),
]
