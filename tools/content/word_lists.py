"""Hand-curated word lists for Letterlark, grouped by phonics pattern.

Each list is a whitespace-separated string so it is easy to review.
The build script (build_content.py) filters, tags and audits these.
Stages follow the spec: 3-4 CVC, 5 digraphs/doubles, 6 initial blends,
7 final blends, 8 magic e, 9 vowel teams, 10 r-controlled,
11 other vowels, 12 two-syllable / sentence words.
"""

PATTERNS = {
    # ---- Stage 3: short a, short i CVC ----
    "cvc_a": (3, """
        bat cat fat hat mat pat rat sat vat bad dad had mad pad sad tad
        cab dab jab lab nab tab bag lag nag rag sag tag wag bam ham jam ram yam dam
        can fan man pan ran tan van ban cap gap lap map nap rap sap tap yap zap
        fax max tax wax yak pal gas has jag
    """),
    "cvc_i": (3, """
        bit fit hit kit lit pit sit wit bib fib rib bid did hid kid lid rid
        big dig fig jig pig rig wig dim him rim bin fin pin tin win kin
        dip hip lip nip rip sip tip zip fix mix six wiz quiz his
    """),
    # ---- Stage 4: short o, u, e CVC ----
    "cvc_o": (4, """
        cot dot got hot jot lot not pot rot tot cob job lob mob rob sob
        cod god nod pod rod sod bog cog dog fog hog jog log mom pop top hop mop cop
        box fox pox ox on
    """),
    "cvc_u": (4, """
        but cut gut hut nut rut tub cub hub rub sub bud cud dud mud bug dug hug jug
        lug mug rug tug bum gum hum sum yum bun fun gun nun pun run sun cup pup
        bus yup fuzz
    """),
    "cvc_e": (4, """
        bet get jet let met net pet set vet wet yet bed fed led red wed
        beg keg leg peg den hen men pen ten yes web gem hem
    """),
    # ---- Stage 5: digraphs and doubles ----
    "digraph_sh": (5, """
        ship shop shut shed shin shell shot shack shag dish fish wish rush gush hush
        mush lash mash cash dash bash rash gash sash
    """),
    "digraph_ch": (5, """
        chip chop chin chat chick check chess much such rich itch catch match patch
        batch hatch fetch ditch pitch witch latch
    """),
    "digraph_th": (5, """
        thin thick that this then them math path bath moth with thud
    """),
    "digraph_wh": (5, """
        when whip whiz which whack
    """),
    "digraph_ck": (5, """
        back pack rack sack tack jack lack deck neck peck kick lick pick sick tick wick
        dock lock rock sock duck luck muck puck suck tuck
    """),
    "digraph_ng": (5, """
        bang hang rang sang king ring sing wing ding long song gong hung lung rung sung
    """),
    "double": (5, """
        bell fell sell tell well yell hill fill mill pill will doll dull gull hull
        mess less boss moss toss kiss miss hiss fuss buzz jazz fizz puff huff cuff
        off cliff stuff
    """),
    # ---- Stage 6: initial blends ----
    "blend_l": (6, """
        black blob block blot blush clap clam clip clog clock club flag flap flat
        flip flop fled glad glum plan plot plug plum plus slam slap sled slid slip slot slug
        class glass
    """),
    "blend_r": (6, """
        brag brick brim crab crib crop crack cross drag drip drop drum drum dress frog
        from grab grin grip grub prop press trap trip trim truck trick
    """),
    "blend_s": (6, """
        scab scan skid skin skip skit smack smell snack snap snip snug spin spit spot
        spell stack step stop stem stub stuck swam swim swing scrub splash strap string
        strip spring
    """),
    "blend_tw": (6, """
        twig twin
    """),
    # ---- Stage 7: final blends ----
    "final_blend": (7, """
        band hand land sand bend lend mend send tend wind bond fond pond fund
        camp damp lamp ramp jump bump dump hump lump pump
        best nest pest rest test vest west fast last mast past cast list mist fist dust must rust
        belt felt melt held help yelp gift lift raft soft left tent dent bent sent rent went hint mint
        ant pant plant hunt punt bunt tusk desk mask ask risk
        milk silk hulk bulb film elf self shelf golf
        sink pink wink link drink think bank tank sank pink skunk trunk junk bunk
    """),
    # ---- Stage 8: magic e ----
    "magic_a": (8, """
        cake bake lake make rake take wake gate late date hate plate skate cane lane mane
        cape tape grape game name same tame came gave cave wave save shake snake flame
        race face lace place space vase made shade trade blade
    """),
    "magic_i": (8, """
        bike hike like kite bite site dine fine line mine nine pine vine wine dime time lime
        hide ride side slide wide bride five dive hive drive pipe ripe wipe
        file mile smile pile tile rise prize nice mice rice slice price spine white
    """),
    "magic_o": (8, """
        bone cone zone stone phone hole mole pole role hose nose rose close home dome rope
        hope note vote code rode globe joke poke smoke woke spoke stove
    """),
    "magic_u": (8, """
        cube tube tune cute mule huge rule flute
    """),
    "magic_e": (8, """
        pete these theme
    """),
    # ---- Stage 9: vowel teams ----
    "team_ai": (9, """
        rain pain gain main wait nail mail sail tail pail snail train brain chain paint
        paid maid aid trail
    """),
    "team_ay": (9, """
        day hay lay may pay say way play stay gray tray clay pray spray
    """),
    "team_ee": (9, """
        bee see tree free knee three feet meet beet seed feed need weed deep keep jeep peep
        sheep sleep sweep beef reef week seek peek cheek green queen teeth wheel feel heel
        sweet street steep
    """),
    "team_ea": (9, """
        sea tea pea eat beat heat meat neat seat bead read lead leaf beach peach reach teach
        bean jean mean clean dream cream team steam ear hear near tear year beak leak peak speak
    """),
    "team_oa": (9, """
        boat coat goat road toad load soap oak soak coal foal goal loaf foam roam float
        toast coast roast
    """),
    "team_ow_long": (9, """
        bow low mow row show slow snow tow grow blow crow throw bowl own
    """),
    "team_igh": (9, """
        high sigh night light right sight tight fight might bright flight
    """),
    "team_y_long_i": (9, """
        by my fly try cry dry fry sky shy spy why
    """),
    # ---- Stage 10: r-controlled ----
    "r_ar": (10, """
        car bar far jar tar star arm art cart dart part park bark dark yard card hard farm
        barn yarn sharp shark scarf
    """),
    "r_or": (10, """
        for or fork cork pork corn horn born torn worn sort short sport storm north porch
        horse more core sore store shore snore
    """),
    "r_er": (10, """
        her herd fern term perch
    """),
    "r_ir": (10, """
        bird girl first shirt skirt dirt third firm stir sir
    """),
    "r_ur": (10, """
        fur burn turn hurt curl purr surf church curb nurse purple turtle
    """),
    # ---- Stage 11: other vowels ----
    "oo_long": (11, """
        moon soon noon spoon food mood boot hoot root shoot tooth room zoom broom pool tool
        cool school too zoo boo moo roof hoop loop
    """),
    "oo_short": (11, """
        book cook hook look took good wood foot hood wool
    """),
    "ou": (11, """
        out shout loud cloud proud mouse house mouth south round sound found ground pound
        count couch ouch
    """),
    "ow_cow": (11, """
        cow how now wow bow down town gown brown crown clown owl howl growl towel flower
    """),
    "oi": (11, """
        oil boil coil soil foil coin join point noise
    """),
    "oy": (11, """
        boy toy joy soy
    """),
    "aw": (11, """
        saw paw raw jaw law draw claw straw yawn lawn dawn crawl
    """),
    "au": (11, """
        haul sauce
    """),
    # ---- Stage 12: two-syllable and story words ----
    "two_syllable": (12, """
        rabbit kitten mitten muffin napkin picnic magnet basket button puppet pocket rocket
        jacket ticket bucket robin cabin wagon dragon lemon melon seven sunset hotdog
        cupcake popcorn sandbox bathtub laptop pumpkin chipmunk hamster tiger spider zebra
        apple table purple turtle pencil paper water winter summer sister mother father
        baby happy funny sunny bunny puppy kitty candy pony party jelly belly
        monkey donkey turkey honey money
        garden pizza panda koala banana tomato potato
        balloon cookie teddy carrot cherry
    """),
}

# Dolch sight words (public domain lists, 1936/1948). Pre-primer to grade 3 (220) + nouns (95).
DOLCH = {
    "pre_primer": """a and away big blue can come down find for funny go help here I in is it jump
        little look make me my not one play red run said see the three to two up we where yellow you""",
    "primer": """all am are at ate be black brown but came did do eat four get good have he into like
        must new no now on our out please pretty ran ride saw say she so soon that there they this too
        under want was well went what white who will with yes""",
    "first": """after again an any as ask by could every fly from give going had has her him his how just
        know let live may of old once open over put round some stop take thank them then think walk were when""",
    "second": """always around because been before best both buy call cold does don't fast first five found
        gave goes green its made many off or pull read right sing sit sleep tell their these those upon us use
        very wash which why wish work would write your""",
    "third": """about better bring carry clean cut done draw drink eight fall far full got grow hold hot hurt
        if keep kind laugh light long much myself never only own pick seven shall show six small start ten
        today together try warm""",
    "nouns": """apple baby back ball bear bed bell bird birthday boat box boy bread brother cake car cat chair
        chicken children Christmas coat corn cow day dog doll door duck egg eye farm farmer father feet fire fish
        floor flower game garden girl goodbye grass ground hand head hill home horse house kitty leg letter man
        men milk money morning mother name nest night paper party picture pig rabbit rain ring robin Santa Claus
        school seed sheep shoe sister snow song squirrel stick street sun table thing time top toy tree watch
        water way wind window wood""",
}

# Extra picture vocabulary (nouns a 3-6 year old names), any spelling pattern.
# These appear in picture games (Picture Match, Memory Flip, First Sound, Rhyme) and listening games.
PICTURE_VOCAB = """
    insect ant bat bear bee beetle bird bug butterfly camel cat caterpillar chicken cow crab crocodile deer dog
    dolphin dove duck eagle elephant fish flamingo fly fox frog giraffe goat gorilla hamster hedgehog hippo
    horse kangaroo koala ladybug leopard lion lizard llama lobster monkey mouse octopus otter owl panda
    parrot peacock penguin pig poodle rabbit raccoon ram rhino rooster scorpion seal shark sheep shrimp
    skunk sloth snail snake spider squid squirrel swan tiger turkey turtle unicorn whale wolf worm zebra
    dinosaur beaver bison badger bat hen chick lamb mammoth orangutan sauropod trex
    apple avocado bacon bagel banana bread broccoli burger butter cake candy carrot cheese cherry chestnut
    coconut cookie corn croissant cucumber cupcake donut egg eggplant fries garlic grapes honey kiwi lemon
    lettuce lollipop mango melon milk mushroom noodles olive onion orange pancakes peach peanut pear peas
    pepper pie pineapple pizza popcorn potato pretzel pumpkin rice salad sandwich soup strawberry taco tea
    tomato waffle watermelon juice jam pudding
    ball balloon bike book boat box bus car crayon doll drum gift kite puzzle robot rocket teddy train truck
    yoyo blocks top wagon trumpet guitar violin piano bell
    bed chair clock couch cup door fork key lamp mirror pan pen pencil plate scissors soap spoon sponge
    table toothbrush umbrella vase window bucket basket broom candle magnet ladder hammer
    bag boot cap coat dress gloves hat jeans mitten shirt shoe sock scarf crown glasses ring watch
    arm ear eye foot hand leg lips nose tooth brain bone
    cloud fire flower leaf moon mountain rain rainbow rock snow star sun tree volcano wave cactus shell
    snowflake tornado comet planet island
    airplane ambulance anchor helicopter tractor taxi ship sled skateboard bicycle scooter van
    house tent castle barn school bridge
    heart circle square triangle
    baby boy girl king queen
    nest egg web feather paw
"""

# Words never used regardless of source (homographs that break decoding, unpleasant, or adult).
BLOCKLIST = set("""
    gun guns gut guts god kill hate dead die sexy sex hell damn drunk beer wine cigar smoke smoking
    bomb knife sword blood witch god gash rash pox hag gag nun dud cud rut lug bum pun punt bunt sod rot
    tad cad jag fib nab rig kin wit lob mob jot tot cod vat lad yap shag gush mush bash bigot
    read lead tear wind bow live close row does wound minute
    pork wine hulk mob ditch witch dope weed pot crack junk smack swig sag
    christmas santa claus
    snob scat keg kegs wiz scorn gripe toil muck lurk prim snub drab nag fume throb frail cowl sown sped
    moneys pinks fives nines sevens sixes threes teas creams dawns snows grays clays hays silks boos toasts
    sauces hams gums moles pant hulk pox brat brats drug drugs jerk smack crush prowl clung
""".split())

# ---- Additions to reach a full bank ----
PATTERNS.update({
    "cvc_extra": (4, """
        cap wag hog tub sip nod fed pen bin hum pet dug zap rap lap bud fun sum yum mud
        kid hip jog tin bus web den cob gum pup hut rib wig lid jab ham ran nap
    """),
    "blend_more": (6, """
        brat bred brim cram crisp drab drug flock fluff frill glob gloss grill grass plop plank
        prim scat sniff snob snub spat sped spun stab stag stiff stomp stub swell swig trot tram
        trust twist clan clasp click cling clung crust drift frost glint grand grunt print scalp
        skunk slant sling slink smash snack splint sprint strand struck brush crash crush flash
        fresh shrub shrimp thrill throb
    """),
    "magic_more": (8, """
        ape bake brake crane drape flake grade grape graze haze maze plane quake scrape stage
        bike chime crime glide gripe pride quite shine spice stride strike stripe swipe tribe twine
        broke drove froze grove lone quote scone slope stroke throne those whole
        cure fume mute prune
    """),
    "team_more": (9, """
        bait braid faint frail grain jail quail raid saint stain strain waist bay jay ray tray sway
        bleed breeze creek fleet greed sheet sleet speed sneeze tweet wheat bleach dream flea
        grease least lean plead scream sneak squeak treat wheat boast cloak croak groan moan throat
        blown flown glow grown shown sown might fright plight slight
    """),
    "r_more": (10, """
        art bark charm chart harm lark march mark scar smart spark start yarn arch
        cord fort scorn snort stork thorn torch
        clerk germ jerk nerve serve verb
        chirp firm stir swirl twirl whirl
        blur burst churn curve lurk spur
    """),
    "other_more": (11, """
        bloom boost booth gloom goose loose moose proof scoop snoop stool swoop troop
        brook crook shook stood
        bounce cloud flour grouch our scout snout sprout trout
        bow chow cowl drown frown prowl scowl vowel
        broil choice joint moist spoil toil
        annoy cowboy enjoy oyster royal
        brawl dawn fawn hawk prawn shawl squawk
        cause fault haunt launch pause
    """),
})
PATTERNS["compound"] = (12, """
    sunset sunlight sunshine rainbow raincoat snowman snowball cupcake pancake popcorn
    football baseball basketball bathtub bedtime bedroom toothbrush toothpaste goldfish
    starfish jellyfish ladybug butterfly sandbox playground backpack lunchbox mailbox
    doghouse birdhouse treehouse firefly grasshopper seashell seaweed sailboat airplane
    bookshelf cowboy daytime nighttime weekend inside outside upstairs downstairs
    pinecone hilltop teapot teacup cartwheel windmill sidewalk footprint homework
    lipstick moonlight rosebud sandcastle snowflake strawberry blueberry watermelon
    pineapple notebook haircut doorbell eyelash fingernail shoelace
""")
PATTERNS["ing"] = (11, """
    running jumping hopping sitting swimming digging hugging clapping skipping napping
    shopping stopping winning batting jogging rubbing tapping mopping zipping
    eating sleeping reading singing playing looking cooking walking talking drinking
    painting kicking picking packing ringing fishing rocking resting helping melting
    flying crying drawing growing throwing riding hiding baking making taking smiling
    dancing skating waving
""")
PATTERNS["ed_suffix"] = (12, """
    jumped helped kicked looked picked packed rocked walked talked cooked
    played rained yelled smelled filled spilled pulled
    landed rested melted painted planted
""")

# Listening vocabulary: action and describing words (spoken, no picture needed).
LISTEN_VOCAB = """
    above across afraid alone angry asleep awake bake bark beautiful behind below beside blow bounce
    brave breakfast bright bubble build busy calm careful catch cheer chew circle clap climb close
    cold colorful crunchy curly dance dark deep dinner dizzy empty early easy enormous fast feel find
    fix float fold friend friendly fuzzy gentle giggle glue grumpy hairy happy heavy hello hide high
    hold hungry hurry jolly juicy kind kick knock large late lazy light little loud lucky lunch march
    messy middle mix noisy pat peek pet plain pour proud push quiet quick rainy roll rough round
    shake share shiny shout silly sleepy slow small smooth sneeze soft sour sparkly splash sticky
    stretch strong sunny super sweet tall tickle tidy tiny tired under wiggle windy wobble young zoom
    morning evening afternoon yesterday tomorrow today
    family friend grandma grandpa teacher doctor
"""
