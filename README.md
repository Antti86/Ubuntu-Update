# Ubuntu Update Script

Bash-skripti Ubuntu-järjestelmän pakettipäivitysten suorittamiseen.

Skripti:

* päivittää APT-pakettiluettelon
* asentaa saatavilla olevat pakettipäivitykset
* estää tietokoneen lukittumisen ja valmiustilaan siirtymisen päivityksen aikana
* voi haluttaessa sammuttaa tietokoneen onnistuneen päivityksen jälkeen
* poistaa valmiustilan estot automaattisesti päivityksen päätyttyä

## Toiminnot

Päivityksen aikana suoritetaan:

```bash
sudo apt-get update
sudo apt-get upgrade
```

Päivityksen ajaksi käytetään seuraavia työkaluja:

* `gnome-session-inhibit` estää GNOME-istunnon lukittumisen ja idle-tilan
* `systemd-inhibit` estää järjestelmän valmiustilan, horrostilan ja sammutuksen

Estot poistuvat automaattisesti, kun päivityskomento päättyy.

Tietokone sammutetaan päivityksen jälkeen vain silloin, kun skripti käynnistetään `--shutdown`-valinnalla ja päivitys valmistuu onnistuneesti.

## Vaatimukset

Skripti on tarkoitettu Ubuntu-järjestelmälle, jossa käytetään:

* Bash-komentotulkkia
* APT-paketinhallintaa
* systemd-järjestelmää
* sudo-oikeuksia

GNOME-työpöytäympäristössä skripti käyttää myös `gnome-session-inhibit`-komentoa.

Jos GNOME-istuntoa ei tunnisteta, skripti käyttää pelkkää `systemd-inhibit`-estoa.

## Asennus

Kloonaa repositorio:

```bash
git clone <repository-url>
cd <repository-directory>
```

Anna skriptille suoritusoikeus:

```bash
chmod +x ubuntu-update.sh
```

Skriptin voi myös ladata yksittäisenä tiedostona ja antaa sille suoritusoikeuden samalla komennolla.

## Käyttö

### Tavallinen päivitys

```bash
./ubuntu-update.sh
```

Skripti päivittää järjestelmän, mutta ei sammuta tietokonetta päivityksen jälkeen.

### Päivitys ja automaattinen sammutus

```bash
./ubuntu-update.sh --shutdown
```

Tietokone sammutetaan vain, jos sekä pakettiluettelon päivitys että pakettien asentaminen onnistuvat.

Jos päivitys epäonnistuu tai keskeytetään, tietokonetta ei sammuteta.

### Ohjeen näyttäminen

```bash
./ubuntu-update.sh --help
```

Lyhyempi muoto:

```bash
./ubuntu-update.sh -h
```

## Skriptiä ei ajeta sudolla

Käynnistä skripti tavallisena käyttäjänä:

```bash
./ubuntu-update.sh
```

Älä käynnistä sitä näin:

```bash
sudo ./ubuntu-update.sh
```

Skripti pyytää itse sudo-oikeudet niitä vaativia komentoja varten.

Tavallisena käyttäjänä käynnistäminen on tärkeää, jotta GNOME-istunnon lukituksen ja idle-tilan esto toimii oikeassa käyttäjäistunnossa.

## Päivitysten vahvistaminen

Skripti ei käytä automaattista `-y`-valintaa:

```bash
sudo apt-get upgrade
```

APT näyttää päivitettävät paketit ja pyytää käyttäjältä vahvistuksen ennen niiden asentamista.

Kun vahvistus on annettu, päivityksen voi jättää suorittumaan. Jos skripti käynnistettiin `--shutdown`-valinnalla, tietokone sammutetaan onnistuneen päivityksen jälkeen.

## Valmiustilan estäminen

GNOME-istunnossa päivitys suoritetaan käytännössä seuraavien estojen sisällä:

```bash
gnome-session-inhibit \
    --app-id "ubuntu-update-script" \
    --reason "Järjestelmäpäivitys on käynnissä" \
    --inhibit "idle:suspend"
```

Lisäksi käytetään systemd-estäjää:

```bash
systemd-inhibit \
    --what="sleep:idle:shutdown" \
    --who="ubuntu-update-script" \
    --why="Järjestelmäpäivitys on käynnissä" \
    --mode="block"
```

Näiden tarkoitus on estää päivityksen keskeytyminen esimerkiksi automaattisen valmiustilan vuoksi.

Estot ovat voimassa vain päivityskomennon suorituksen ajan.

## Virhetilanteet

Skripti lopettaa suorituksen, jos:

* `apt-get update` epäonnistuu
* `apt-get upgrade` epäonnistuu
* päivitys keskeytetään
* käytetään tuntematonta komentorivivalintaa
* skripti käynnistetään root-käyttäjänä

Virhetilanteessa:

* tietokonetta ei sammuteta
* valmiustilan estot vapautetaan
* sudo-istuntoa ylläpitävä taustaprosessi lopetetaan

## Eston testaaminen

GNOME-eston voi testata ilman varsinaista päivitystä:

```bash
gnome-session-inhibit \
    --app-id "ubuntu-update-script" \
    --reason "Eston testaus" \
    --inhibit "idle:suspend" \
    sleep 30
```

Komento pitää eston aktiivisena 30 sekunnin ajan.

Aktiiviset GNOME-estot voi tarkistaa toisessa terminaalissa:

```bash
gnome-session-inhibit --list
```

systemd-estot voi tarkistaa komennolla:

```bash
systemd-inhibit --list
```

## Ubuntu-versiopäivitykset

Tämä skripti päivittää nykyiseen Ubuntu-versioon asennetut paketit.

Se ei päivitä käyttöjärjestelmää Ubuntu-versiosta toiseen. Esimerkiksi Ubuntu 24.04 LTS:n päivittäminen myöhempään Ubuntu-julkaisuun tehdään erikseen Ubuntu-versionpäivitystyökalulla:

```bash
sudo do-release-upgrade
```

Käyttöjärjestelmän versiopäivitystä ei ole tarkoituksella sisällytetty tähän skriptiin.

## Huomioitavaa

Päivitystä ei kannata keskeyttää tietokoneen virtapainikkeesta tai irrottamalla virtajohtoa.

Erityisesti kannettavalla tietokoneella on suositeltavaa:

* pitää verkkovirtajohto kytkettynä
* varmistaa toimiva verkkoyhteys
* sulkea tarpeettomat ohjelmat ennen päivitystä
* käynnistää tietokone uudelleen, jos päivitys sitä edellyttää

Skripti ei tällä hetkellä käynnistä tietokonetta automaattisesti uudelleen.

## Lisenssi

Voit käyttää, muokata ja jakaa skriptiä vapaasti.

Halutessasi voit lisätä repositorioon esimerkiksi MIT-lisenssin.
