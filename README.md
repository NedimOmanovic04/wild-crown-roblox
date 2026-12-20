# Divlja kruna

Otvori **DivljaKruna.rbxl** u Roblox Studiju i pritisni **F5**. Sve potrebno za igru već je u ovom fajlu. Ako vidiš samo mapu, u načinu si uređivanja. Za povratak iz igre u uređivanje koristi **Shift + F5**.

## Prvi lov

1. Izaberi **Mesojedi** ili pritisni **1**. Počinješ kao miš.
2. Drži **W** i pokupi tri zlatne iskre ispred sebe da postaneš mačka.
3. Približi se zecu i drži **F** za napad. Kada vidiš svijetli obris oko životinje, blizu si. Uspješan lov ti vraća dio zdravlja i donosi XP.
4. Nastavi skupljati iskre i loviti. Kao boss dobijaš bod za nadogradnju, a zatim po jedan na svakih 45 XP dok ne popuniš nadogradnje.

| Tipka ili dugme | Šta radi |
| --- | --- |
| W A S D | Kretanje u odnosu na kameru |
| Lijevi Shift | Sprint dok imaš energije |
| Lijevi klik ili F | Napad na životinju ili igrača u blizini. Drži za ponavljanje. |
| Desni klik i pomjeranje miša | Okretanje kamere |
| Točkić miša | Približavanje i udaljavanje kamere |
| Space | Skok na kopnu ili uspon u vodi i zraku |
| Lijevi Ctrl ili Q | Spuštanje u vodi i zraku |
| E | Posebna moć bossa, jednom u 8 sekundi |
| 1, 2, 3 dok si boss | Povećaj zdravlje, snagu ili brzinu |
| Promijeni put | Novi početak na prvom stadiju. Bodovi bossa za svaki put ostaju tokom iste sesije. |

## Četiri puta

| Put | Evolucije | Posebna moć |
| --- | --- | --- |
| Mesojedi | Miš → Mačka → Lisica → Pas → Vuk → Pakleni vuk | Vatreni urlik oštećuje i usporava obližnje protivnike. |
| Biljojedi | Zec → Srna → Jelen → Los → Slon → Drevni mamut | Zemljotres nakratko zaustavlja protivnike. |
| Vodeni svijet | Sardina → Pirana → Sabljarka → Morski pas → Orka → Leviatan | Vrtlog privlači protivnike. |
| Ptice | Vrabac → Šojka → Sova → Sokol → Orao → Feniks | Vatreni krug nanosi štetu i vraća zdravlje. |

Štit štiti prvih šest sekundi nakon pojavljivanja. Napad na drugog igrača prekida zaštitu. Nakon poraza gubiš jedan stadij i XP tog stadija. Nadogradnje bossa se ponovo aktiviraju kad se vratiš na šesti stadij.

## Testiranje

Za dva igrača zaustavi trenutni test. U padajućem meniju pored plavog dugmeta Play odaberi **Server & Clients**, postavi dva klijenta i pokreni test. U oba prozora izaberi isti put i pričekaj da istekne štit. Test koristi više memorije od obične igre.

Prototip radi lokalno. Nema javne objave ni trajnog spremanja nakon izlaska. Nije potrebno omogućiti pristup API servisima.

## Izvor projekta

Luau skripte su u folderu `src`. Modeli i scena nastaju iz skripti u `build`. Konačni fajl je samostalan i može se uređivati u Studiju. Promjene iz Studija se ne prenose automatski nazad u izvorni kod.

Za ponovno generisanje iz izvornog koda pomoću Lune 0.11.2 pokreni `lune run build NovaKopija.rbxl` iz foldera projekta. Drugo ime čuva tvoje izmjene iz Studija. Za provjeru pravila koristi `lune run test/rules`. Test `test/studio.luau` je namijenjen naredbi RunScript u Studiju na privremenoj kopiji igre.
