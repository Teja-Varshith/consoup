"""Plain-language notes on recent Bills, bundled with the app.

    python scripts/bills_explained.py     # writes assets/bills_explained.json

Written by an AI model (Claude) in December 2026 from the Bills and debate records
that Parliament publishes on sansad.in, and not checked by a lawyer. The app says so.
A Bill not listed here is explained by the server in backend/ once that is running.

`text` is the version that was read: a Bill can change after it is introduced.
In `affects`, the words before the colon are who; the rest is how.
"""

import json
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "bills_explained.json"
SANSAD = "https://sansad.in/getFile/dms/fetch/"

DELIMITATION_DEBATE = {
    "summary": "Members debated this Bill together with its companion Bill. The argument was less about seats "
               "for women, which had wide support, and more about how the new seats are shared between States.",
    "support": [
        "Every State's seats go up by the same percentage, so no State loses its share for having controlled its population.",
        "The shares stay fixed until 2051, which southern States had asked for.",
        "Women get reserved seats sooner than they would have under the 2023 law.",
    ],
    "concerns": [
        "Some members said the real aim was more seats, not women's reservation.",
        "The Commission's orders cannot be questioned in court.",
        "The Opposition said its requests for an all-party meeting were not met.",
        "Some wanted the present seats frozen for another 25 years, because birth rates still differ widely between States.",
        "Members asked for the Opposition to have a say in choosing the Commission.",
    ],
    "reply": "",
    "sourceUrl": SANSAD + "3204fd85-894e-4aee-aee4-c759a39cd2f4?source=dsp2",
}

BILLS = {
    "ls-g-2026-183": dict(
        text="introduced", topic="Land and roads",
        short="A new way to appeal when land is taken for a highway.",
        summary="When the government takes land for a National Highway, it pays the owner. Today an owner who thinks "
                "the amount is too low goes to arbitration, and courts have questioned that system. This Bill would "
                "replace it with a proper appeal, and then the High Court.",
        changes=["Arbitration over compensation ends. An appeal authority takes its place.",
                 "The appeal authority gets six months to decide.",
                 "After that, either side can go to the High Court within six months. The court can allow six more for a good reason.",
                 "Disputes over who owns the land, or how money is split, go to the civil court.",
                 "Notices must be published in the State's language and put online."],
        affects=["Landowners and farmers: a clearer route, with deadlines, to challenge the amount they are offered.",
                 "Highway authorities: fixed time limits for each stage of taking land."],
        impact="Someone whose land is taken would know where to appeal and how long it should take. Payment is meant to go straight to their bank account."),
    "ls-g-2026-184": dict(
        text="introduced", topic="Farming",
        short="Two more seats for growers on the Tobacco Board, and fines instead of prosecution.",
        summary="The Tobacco Board looks after Virginia tobacco, the kind used mostly in cigarettes. The Bill would update a "
                "1975 law by giving growers more say and making small breaches a matter of fines rather than criminal cases.",
        changes=["Growers' members on the Board go up from six to eight.",
                 "Minor and technical offences lead to a money penalty, not prosecution.",
                 "Obstructing Board officers stays a crime.",
                 "Registration becomes simpler.",
                 "There is a set process for deciding penalties and for appeals."],
        affects=["Virginia tobacco growers: more seats on the Board and less paperwork.",
                 "Traders: fines rather than criminal cases for small mistakes."],
        impact="Growers would have a stronger voice. The Bill is about how the trade is regulated and does not deal with smoking rules."),
    "ls-g-2026-185": dict(
        text="introduced", topic="Transport",
        short="Penalty points on licences, e-scooters from 16, and medical certificates only from 60.",
        summary="A wide set of changes to the Motor Vehicles Act. It would make licences and permits easier to manage, bring "
                "in penalty points for repeat offenders, and help accident victims get money sooner.",
        changes=["A points system for repeat offenders, linked to the driving licence.",
                 "Medical certificates for a licence would be needed from age 60, not 40.",
                 "Those aged 16 to 18 could ride electric two-wheelers under 1,500 watts that go no faster than 40 km/h.",
                 "Speeding penalties would depend on the vehicle and how far over the limit it was.",
                 "A private vehicle could keep its old number for up to five years after moving State, up from 12 months.",
                 "Accident tribunals could order interim payments while a case goes on."],
        affects=["Drivers: fewer medical checks, but points for repeat offences.",
                 "Teenagers from 16: legal access to low-power electric two-wheelers.",
                 "Accident victims: possible early payment and quicker settlements.",
                 "Owners of uninsured vehicles: the vehicle could be detained."],
        impact="Everyday things like renewing a licence or moving State would get simpler, while repeat offenders could face consequences on their licence."),
    "rs-g-2026-CIX": dict(
        text="introduced", topic="Business",
        short="Lets sounds and smells be trade marks, and speeds up registration.",
        summary="A trade mark is a name, logo or sign that tells buyers who made something. The Bill would widen what "
                "counts as one and put time limits on registering and opposing marks.",
        changes=["Sounds and smells could be registered as trade marks.",
                 "Examination and opposition would follow fixed timelines.",
                 "Applicants could pay for a faster decision.",
                 "The list of well-known marks would be renewed every ten years.",
                 "Punishment for counterfeiting would turn on whether it was done on a commercial scale."],
        affects=["Small businesses and start-ups: quicker protection for their brand.",
                 "Counterfeiters: stronger enforcement when they work at commercial scale."],
        impact="A business could expect a decision on its brand name within set time limits."),
    "rs-g-2026-CVI": dict(
        text="introduced", topic="Transport",
        short="Rules for bullet trains, and tougher punishment for stone-pelting and theft on trains.",
        summary="India's first high-speed rail line is close to opening, and the 1989 railway law does not cover it. The Bill "
                "creates a legal framework for such trains and adds specific punishments for acts that put trains and "
                "passengers in danger.",
        changes=["The government could name certain railways, such as high-speed lines, and make separate rules for them.",
                 "Those railways could be exempted from parts of the 1989 Act.",
                 "Specific punishments for throwing stones or burning objects at trains and for putting things on the track.",
                 "Specific punishments for drugging passengers and for snatching phones, jewellery or luggage.",
                 "Penalties for taking items such as linen or damaging seats.",
                 "Cases of deliberately wrecking a train could be handled by the National Investigation Agency."],
        affects=["Passengers: specific offences to protect them from theft, drugging and attacks on trains.",
                 "High-speed rail projects: a legal basis to run, get certified and settle claims."],
        impact="Bullet trains could begin running under their own rules, which the government would write later."),
    "rs-g-2026-CVII": dict(
        text="introduced", topic="Business",
        short="Stronger protection for names like Darjeeling tea, with no renewal needed.",
        summary="A geographical indication, or GI tag, protects the name of a product tied to a place, such as Darjeeling tea. "
                "The Bill would let all genuine producers use the tag and make it harder to imitate.",
        changes=["Producers could use the GI name without registering one by one as authorised users.",
                 "Phrases like “Darjeeling type” or “style” on imitations would not be allowed for any GI.",
                 "A GI would stay valid without being renewed.",
                 "Central and State agencies could take action on behalf of producers.",
                 "India could recognise foreign GIs under agreements with other countries."],
        affects=["Farmers, weavers and artisans: easier use of their product's name and help enforcing it.",
                 "Sellers of imitations: clearer limits on borrowing a famous name."],
        impact="A weaver or grower would find it easier to benefit from a tag their region already holds."),
    "rs-g-2026-CVIII": dict(
        text="introduced", topic="Business",
        short="Protects app screens and icons, and gives designers a year to test the market.",
        summary="This Bill would update the law that protects how products look. It would cover digital designs for the first "
                "time in clear words and give designers more time before they have to file.",
        changes=["App screens, icons and animated designs are clearly covered.",
                 "Designers could show a design publicly and still file within twelve months.",
                 "A new design could be kept out of public view for up to twelve months after filing.",
                 "Up to 100 designs of the same class could go in one application.",
                 "Courts could award damages without proof of the exact loss.",
                 "Unregistered designs would get copyright for 15 years."],
        affects=["Designers and app makers: protection for screens and icons.",
                 "Small firms: one application for many designs, and the option to sue from where they live."],
        impact="A designer could launch first, see if people like the product, and then decide whether to register."),
    "ls-g-2026-167": dict(
        text="introduced", topic="Banking",
        short="Raises the limit on foreign investment in public sector banks from 20% to 49%.",
        summary="The Bill would change how public sector banks, including State Bank of India, are run. It would let them raise "
                "more money from abroad while the government stays the owner, and reshape their boards.",
        changes=["Foreign investment could go up to 49%, from 20% now.",
                 "Each board must have at least one woman independent director.",
                 "Board members could come from fields such as technology, risk and green finance.",
                 "SBI's Local Boards would be abolished.",
                 "In SBI, nobody except the government could hold 5% or more without the Reserve Bank's approval."],
        affects=["Public sector banks: a wider source of capital and smaller, more specialised boards.",
                 "Foreign investors: room to own a larger share."],
        impact="Banks could raise more money to lend. The Bill says public ownership and control would remain."),
    "ls-g-2026-170": dict(
        text="introduced", topic="Money",
        short="Lets the government spend up to ₹1,57,702 crore more this year.",
        summary="The government cannot spend from the Consolidated Fund of India unless Parliament agrees. This Bill allows up "
                "to ₹1,57,702.19 crore beyond what was approved earlier for 2026-27.",
        changes=["About ₹40,426 crore is for the Department of Fertilisers.",
                 "About ₹12,664 crore is for food and public distribution.",
                 "About ₹2,059 crore is for atomic energy.",
                 "The money can only be used for the purposes listed in the Bill."],
        affects=["Ministries: permission to spend more before 31 March 2027.",
                 "Taxpayers: a public list of where the extra money goes."],
        impact="Schemes that were running short can be funded. Articles 114 and 115 of the Constitution require this step."),
    "ls-g-2026-163": dict(
        text="introduced", topic="Tax",
        short="Removes the power to arrest under GST and drops notices for small dues.",
        summary="These changes to GST law were recommended by the GST Council. They aim to make life easier for taxpayers and "
                "remove some criminal provisions.",
        changes=["The power to arrest under the central GST law is removed.",
                 "No notice will be sent where the tax involved is under ₹10,000.",
                 "Late fees are waived for small taxpayers who file within the month the return was due.",
                 "A cancelled registration can come back automatically in some cases.",
                 "Refund rules are eased so that businesses' money is not stuck.",
                 "Some offences are no longer crimes, and minimum punishments go."],
        affects=["Small businesses: fewer notices and less risk from late filing.",
                 "Exporters and manufacturers: smoother refunds."],
        impact="A small trader who files a few days late or has a tiny shortfall should face less trouble."),
    "ls-g-2026-164": dict(
        text="introduced", topic="Tax",
        short="Clears up when services and goods sold abroad count as exports for GST.",
        summary="Exports are free of GST. This Bill settles some unclear cases about what counts as an export, mostly for "
                "firms that serve customers outside India.",
        changes=["The meaning of “export of services” is made clearer.",
                 "Work done in India on goods for a foreign customer is treated as supplied outside India.",
                 "Goods sold to an overseas buyer but delivered in a Special Economic Zone can also get export treatment."],
        affects=["Exporters and service firms: fewer disputes over whether GST applies."],
        impact="Firms that repair, test or process goods for foreign clients get a clearer answer on tax."),
    "ls-g-2026-165": dict(
        text="introduced", topic="Tax",
        short="Brings Union territory GST law in line with the main GST changes.",
        summary="A short companion to the central GST Bill. It makes the same changes for Union territories, starting on 1 April 2027.",
        changes=["Online platforms pay the tax on certain services booked through them.",
                 "The word “arrest” is dropped, matching the central GST law."],
        affects=["Online platforms: the same duty to pay tax in Union territories.",
                 "Businesses in Union territories: the same relief from arrest."],
        impact="On its own it does little. It keeps the rules the same across India."),
    "rs-g-2026-C": dict(
        text="introduced", topic="Housing",
        short="Shields Delhi's slums and unauthorised colonies from punitive action until 2030.",
        summary="Since 2006, special laws have protected certain unauthorised buildings in Delhi from demolition and sealing "
                "while plans to regularise them are worked out. That protection was to end on 31 December 2026. The Bill "
                "extends it by four years.",
        changes=["Protection continues from 1 January 2027 to 31 December 2030.",
                 "It covers slum clusters, unauthorised colonies, village areas, some farm houses and godowns.",
                 "The extra time is for steps under the Delhi Master Plan for 2047."],
        affects=["People in slums and unauthorised colonies in Delhi: continued protection while rehabilitation goes on.",
                 "Delhi's planners: four more years to finish the job."],
        impact="Residents are not made legal owners by this Bill. It keeps punitive action on hold."),
    "rs-g-2026-CI": dict(
        text="introduced", topic="Sport",
        short="Makes supplying banned drugs to athletes a crime.",
        summary="The world anti-doping rules change on 1 January 2027, and this Bill brings Indian law in line. It also goes "
                "after the people who supply or give banned substances to athletes.",
        changes=["Giving a banned substance to an athlete becomes an offence.",
                 "So does trafficking or selling such substances for doping, or prescribing them for it.",
                 "The rules follow the 2027 World Anti-Doping Code."],
        affects=["Coaches, doctors and suppliers: criminal punishment if they help an athlete dope.",
                 "Athletes: updated rules on bans and appeals."],
        impact="Until now the law dealt mainly with sporting bans. This adds criminal cases against those behind doping."),
    "ls-g-2026-158": dict(
        text="passed", topic="Elections",
        short="More MPs, and one-third of seats for women without waiting for a new census.",
        summary="This is now the 107th Amendment to the Constitution. A 2023 amendment reserved one-third of seats for women, "
                "but only after a future census and a redrawing of seats. This change lets it start after the first redrawing "
                "done under the new law, and raises the number of seats by half.",
        changes=["Lok Sabha can have up to 815 members from States and 35 from Union territories.",
                 "Each State's seats in the Lok Sabha and its Assembly go up by 50%.",
                 "A State Assembly can have up to 650 members.",
                 "Women's reservation begins after the first redrawing of seats under this law.",
                 "The number of seats then stays fixed until 2051.",
                 "Jammu and Kashmir's MLAs can vote in the election of the President."],
        affects=["Voters: new and redrawn constituencies.",
                 "Women: one-third of seats in the Lok Sabha and Assemblies.",
                 "States: the same percentage rise for all, so their shares stay about the same."],
        impact="The Lok Sabha will grow well beyond its present 543 seats. None of this changes the sitting House; it applies after the next dissolution.",
        debate=DELIMITATION_DEBATE),
    "ls-g-2026-159": dict(
        text="passed", topic="Elections",
        short="Sets up the Commission that will redraw every constituency.",
        summary="Delimitation means redrawing the borders of constituencies. This law creates the Commission that will do it, so "
                "that the extra seats and women's reservation can take effect. It replaces the Delimitation Act of 2002.",
        changes=["A three-member Commission, led by a serving or former Supreme Court judge.",
                 "The other two are an Election Commissioner and the State's own Election Commissioner.",
                 "In each State, five MPs and five MLAs assist it.",
                 "Its orders are published in the Gazette and in at least two local-language newspapers."],
        affects=["Every voter: your constituency's name or borders may change.",
                 "Parties and candidates: some seats will be new and some reserved for women."],
        impact="Until the Commission finishes, the present constituencies continue.",
        debate=DELIMITATION_DEBATE),
    "ls-g-2026-160": dict(
        text="passed", topic="Elections",
        short="Applies the new seat and women's reservation rules to Delhi, Puducherry and J&K.",
        summary="A companion to the 107th Amendment. It changes the laws that govern Delhi, Puducherry and Jammu and Kashmir so "
                "that their Assemblies follow the same scheme.",
        changes=["The Delimitation Commission will fix the number of elected seats, subject to a minimum.",
                 "Women's reservation follows the same timing as in the States.",
                 "Seats then stay fixed until 2051.",
                 "Puducherry and Jammu and Kashmir get more nominated members."],
        affects=["Voters in Delhi, Puducherry and Jammu and Kashmir: redrawn Assembly seats.",
                 "Women in those Assemblies: reserved seats."],
        impact="It makes the Union territories match the States. The government described it as a follow-on change, not a new policy."),
    "ls-g-2026-153": dict(
        text="passed", topic="Courts",
        short="An independent commission will now pick tribunal members.",
        summary="Tribunals are special courts for subjects such as tax and company law. The Supreme Court struck down parts of the "
                "2021 law on how their members are chosen, saying it hurt judicial independence. This law replaces it.",
        changes=["A National Tribunals Commission will select chairpersons and members.",
                 "A former Supreme Court judge or High Court Chief Justice heads it, with two judicial and two technical members.",
                 "It sets out qualifications, pay, resignation and removal.",
                 "The Tribunals Reforms Act, 2021 is repealed."],
        affects=["People with cases before tribunals: members chosen by a more independent body.",
                 "The government: no longer makes the selection itself."],
        impact="It carries out what the Supreme Court asked for in the Madras Bar Association case."),
    "ls-g-2026-155": dict(
        text="passed", topic="States",
        short="Kerala's official name becomes Keralam.",
        summary="The State Assembly asked in 2024 for the State to be called Keralam, its name in Malayalam. Under Article 3 of "
                "the Constitution only Parliament can change a State's name, and this law does that.",
        changes=["The State of Kerala is known as the State of Keralam.",
                 "The name is changed in Articles 31A and 290A and in the First and Fourth Schedules.",
                 "The State has one year to update its own laws."],
        affects=["People in the State: a new official name, with no change in rights or borders."],
        impact="Existing laws keep working. Only the name changes."),
    "ls-g-2026-140": dict(
        text="passed", topic="Everyday life",
        short="Registering a birth or death after two years now needs a court magistrate.",
        summary="Births and deaths must be registered. This law makes very late registration harder, to push people to do it on time.",
        changes=["Between one and two years late: a District, Sub-Divisional or authorised Executive Magistrate must approve, as before.",
                 "More than two years late: only a Judicial Magistrate of the first class can approve.",
                 "In both cases the facts are checked first and a fee is charged."],
        affects=["Families who registered late or not at all: a harder process after two years.",
                 "Parents of newborns: a strong reason to register early."],
        impact="A birth certificate is used as proof of age and identity, so register within the first year if you can."),
    "ls-g-2026-139": dict(
        text="passed", topic="Education",
        short="Harsher punishment for paper leaks, and trials to finish in three months.",
        summary="After a series of paper leaks, this law toughens the 2024 Act against cheating in public exams. It raises "
                "punishments and sets deadlines for the police and the courts.",
        changes=["Using unfair means: five to ten years in prison and a fine of up to ₹50 lakh. It was three to five years and up to ₹10 lakh.",
                 "Organised cheating: at least seven years in prison and a fine of at least ₹10 crore.",
                 "Exam companies can be fined up to ₹5 crore and barred for eight years.",
                 "Investigation must finish in two months.",
                 "Special fast-track courts must finish the trial within three months of the charge sheet.",
                 "The Centre can set up a Special Task Force for a case."],
        affects=["Students: quicker action when a paper leaks.",
                 "Exam companies and organised gangs: much heavier punishment."],
        impact="Cases that were already pending move to the new fast-track courts.",
        debate={
            "summary": "The Bill was debated soon after large student protests over paper leaks. The parts of the English record "
                       "read for this summary are speeches by critics of the Bill, so the case for it is missing here.",
            "support": [],
            "concerns": [
                "Leaks happen because the existing law is not enforced, not because punishments are too light.",
                "An expert committee made 101 recommendations after the 2024 leak, and critics said they had not been properly carried out.",
                "Many students repeat a year or more to clear NEET, which costs families lakhs of rupees.",
                "The changes were called cosmetic, and some said the whole exam system needs review.",
            ],
            "reply": "",
            "sourceUrl": SANSAD + "c2d23934-de45-40e8-a9a2-e7fcb3ffae22?source=dsp2",
        }),
    "ls-g-2026-128": dict(
        text="passed", topic="Courts",
        short="Four more judges for the Supreme Court.",
        summary="The Supreme Court had 92,101 cases waiting on 1 January 2026. This law raises the number of judges from 33 to 37, "
                "not counting the Chief Justice of India.",
        changes=["The maximum goes from 33 to 37 judges, plus the Chief Justice.",
                 "It replaces an emergency Ordinance and counts from 16 May 2026."],
        affects=["People with cases in the Supreme Court: more judges to hear them.",
                 "The Chief Justice: more room to form larger benches for constitutional questions."],
        impact="In 2025 the Court received 75,410 new cases and finished 65,615, so the pile was growing. More judges are meant to slow that."),
    "ls-g-2026-150": dict(
        text="passed", topic="Tax",
        short="Tax relief for foreign investors, diamond firms and electronics makers.",
        summary="The government brought in urgent tax changes by Ordinance in June 2026, citing global uncertainty. This law "
                "replaces that Ordinance and adds more changes to the Income-tax Act, 2025.",
        changes=["Foreign institutional investors pay no tax on interest or gains from government securities.",
                 "Foreign diamond companies selling rough diamonds get a 15-year exemption.",
                 "Foreign firms that store parts in India for making specified electronics get a 15-year exemption."],
        affects=["Foreign investors: a reason to buy Indian government bonds.",
                 "Electronics and diamond businesses: lower tax for foreign suppliers."],
        impact="It is aimed at bringing in foreign money. These points do not change income tax for salaried people."),
    "rs-g-2026-LIX": dict(
        text="passed", topic="Everyday life",
        short="Disrupting Vande Mataram is now an offence, like the National Anthem.",
        summary="It was already a crime to deliberately stop people singing the National Anthem. This law gives the National Song, "
                "Vande Mataram, the same protection.",
        changes=["It is an offence to intentionally prevent the National Song from being sung.",
                 "It is also an offence to disturb a gathering that is singing it.",
                 "The punishment is up to three years in prison, a fine, or both."],
        affects=["Everyone at public events: the same rule covers the Anthem and the National Song."],
        impact="The law punishes deliberately stopping or disturbing the singing. Its words do not make singing compulsory."),
    "ls-g-2026-79": dict(
        text="passed", topic="Rights",
        short="Narrows who is legally recognised as transgender, and adds a medical board.",
        summary="This changes the 2019 law on transgender persons. It sets a narrower definition, no longer recognises a "
                "person's own sense of gender by itself, and adds new crimes for forcing someone into a transgender identity.",
        changes=["The definition covers groups such as kinner, hijra, aravani and jogta, people with intersex variations, and people forced into the identity.",
                 "It says self-perceived identity and sexual orientation are not covered.",
                 "The District Magistrate decides after looking at a medical board's recommendation.",
                 "The right to a self-perceived gender identity is removed from the 2019 Act.",
                 "Hospitals must report gender-change surgery to the District Magistrate.",
                 "New graded punishments for kidnapping, mutilating or forcing someone into the identity."],
        affects=["Transgender people outside the new definition: they lose recognition under this Act.",
                 "People who are recognised: a certificate that lets them change their first name on documents.",
                 "Victims of forced identity: specific crimes to charge offenders with."],
        impact="The government said the old definition was too vague to work. Getting a certificate now involves a medical board."),
    "ls-g-2025-111": dict(
        text="introduced", topic="Government",
        short="Would remove ministers who spend 30 days in custody, even a Prime Minister.",
        summary="At present the Constitution does not say what happens when a minister is arrested and held. This Bill would "
                "require a minister to go after 30 days in a row in custody for a serious offence.",
        changes=["It applies when the offence can carry five years in prison or more.",
                 "A Union minister is removed by the President on the Prime Minister's advice by the 31st day, or automatically after it.",
                 "A Prime Minister or Chief Minister must resign by the 31st day, or loses the post.",
                 "They can be appointed again after release."],
        affects=["The Prime Minister, Chief Ministers and all ministers: they could lose office without being convicted.",
                 "Voters: a government's head could change because of an arrest."],
        impact="The trigger is custody, not a guilty verdict. As it amends the Constitution, it needs a special majority in each House."),
    "ls-g-2025-110": dict(
        text="passed", topic="Technology",
        short="Bans online games played for money. E-sports stay legal.",
        summary="The law separates games played for money from e-sports and social games. Money games are banned whether they need "
                "skill or luck. E-sports and social games are encouraged.",
        changes=["No one may offer, advertise or handle payments for online money games.",
                 "Offering one: up to three years in prison, a fine of up to ₹1 crore, or both.",
                 "Advertising one: up to two years in prison, a fine of up to ₹50 lakh, or both.",
                 "Repeat offenders get higher, minimum punishments.",
                 "An authority can decide whether a game counts as a money game."],
        affects=["Players: apps where you stake money to win money cannot legally operate.",
                 "Gaming companies, advertisers and payment firms: criminal liability.",
                 "E-sports players: official recognition."],
        impact="The punishments listed are for those who run, advertise or fund such games."),
    "ls-g-2025-197": dict(
        text="passed", topic="Jobs",
        short="Rural job guarantee goes up from 100 days to 125 days a year.",
        summary="Rural families have had a legal right to paid work under the 2005 job guarantee law, known as MGNREGA. This law "
                "sets up a new scheme with 125 days of work a year for each rural household.",
        changes=["125 days of paid unskilled work a year, up from 100.",
                 "States can name busy sowing and harvest periods when this work stops, so farms have labour.",
                 "The Centre decides each State's share of money using set criteria.",
                 "Each State must prepare its own scheme within six months.",
                 "Village plans are linked to national infrastructure planning."],
        affects=["Rural workers: more days guaranteed, but breaks in peak farm season.",
                 "Farmers: more labour available at sowing and harvest.",
                 "States: a fixed share of central money to plan within."],
        impact="A household can ask for up to 25 more days of work. When it can get that work will depend on the farm calendar in its State."),
    "ls-g-2025-194": dict(
        text="introduced", topic="Education",
        short="One body would replace UGC, AICTE and NCTE.",
        summary="Colleges now answer to several regulators. The Bill would replace three of them with a single body for higher "
                "education, as the National Education Policy of 2020 proposed.",
        changes=["The UGC, AICTE and NCTE laws would be repealed.",
                 "A new apex body, the Viksit Bharat Shiksha Adhishthan, takes over.",
                 "It has three councils: one for regulation, one for accreditation and one for standards.",
                 "The Council of Architecture keeps setting standards but does not regulate."],
        affects=["Universities and colleges: one regulator in place of three.",
                 "Students: a common grievance system is promised."],
        impact="Colleges would need fewer separate approvals. The Bill has not been passed, so the present regulators still apply."),
}

LISTS = ("changes", "affects")


def main() -> None:
    for key, b in BILLS.items():
        assert len(b["short"]) <= 95, (key, len(b["short"]))
        assert b["text"] in ("introduced", "passed"), key
        assert all(b[f].strip() for f in ("topic", "summary", "impact")) and all(b[f] for f in LISTS), key
        assert all(": " in a for a in b["affects"]), key
    OUT.write_text(json.dumps(BILLS, ensure_ascii=False, indent=1) + "\n", "utf8")
    print(f"{len(BILLS)} Bills explained")


if __name__ == "__main__":
    main()
