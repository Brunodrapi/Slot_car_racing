"""Tester les commandes de frein dans l'éditeur. Passer l'URL de recette en argument."""
import os
import sys
from playwright.sync_api import sync_playwright


def tester(page):
    page.select_option("#circuit", "castellet")
    page.locator("#poign").tap()
    debut = int(page.input_value("#debut"))
    fin = int(page.input_value("#fin"))
    page.evaluate("""() => {
        const update = Car.prototype.update;
        Car.prototype.update = function (...args) {
            const station = this.s, vitesse = this.v;
            update.apply(this, args);
            mesures.push({station, vitesse, frein: this.braking, gaz: this.throttle, leve: this.offT});
        };
    }""")

    def simuler():
        return page.evaluate("""() => {
            window.mesures = [];
            // Avancer les images de l'essai sans attendre le temps réel.
            const raf = window.requestAnimationFrame;
            let image;
            window.requestAnimationFrame = fn => { image = fn; return 0; };
            try {
                document.querySelector('#essayer').click();
                for (let t = 0; image && t <= 92000; t += 50) {
                    const suivante = image;
                    image = null;
                    suivante(t);
                }
                if (document.querySelector('#essai-rejouer').hidden) throw Error('Essai inachevé');
                document.querySelector('#essai-fermer').click();
                return mesures;
            } finally {
                window.requestAnimationFrame = raf;
            }
        }""")

    def dans_le_virage(mesure):
        return debut + 1 <= mesure["station"] < fin - 1

    passage = [m for m in simuler() if dans_le_virage(m)]
    assert passage
    reprise = next((i for i, m in enumerate(passage) if m["vitesse"] <= 1), len(passage))
    assert all(m["gaz"] == 0 for m in passage[:reprise])
    if reprise < len(passage):
        assert any(m["gaz"] > 0 for m in passage[reprise:])
        assert not any(m["frein"] for m in passage[reprise:])
    assert any(m["frein"] and m["leve"] >= .1 for m in passage)
    nouvelle_fin = debut + 20
    page.fill("#fin", str(nouvelle_fin))
    essai_court = simuler()
    apres = [m for m in essai_court if nouvelle_fin + 1 <= m["station"] < fin - 1]
    assert apres and not any(m["frein"] for m in apres)
    page.fill("#fin", str(fin))
    for i, nom in enumerate(page.locator("#zone option").all_text_contents()):
        if nom.startswith("Auto"):
            page.select_option("#zone", index=i)
            page.locator("#retirer").click()
    page.select_option("#zone", index=0)
    mesures = simuler()
    assert any(dans_le_virage(m) for m in mesures)
    assert not any(m["frein"] for m in mesures)
    assert page.locator("#vitesse").count() == 0
    page.fill("#fin", str(fin - 5))
    assert not any(m["frein"] for m in simuler())
    page.locator("#edition .primary").click()
    assert page.locator("#zone option:checked").inner_text().startswith("Désactivée")
    page.locator("#retirer").click()
    assert any(m["frein"] and dans_le_virage(m) for m in simuler())


with sync_playwright() as pw:
    navigateur = pw.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH"))
    page = navigateur.new_page(**pw.devices["iPhone SE"])
    base = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8237"
    page.goto(base.rstrip("/") + "/freinages.html?v=7")
    tester(page)
    print("Castellet : freinage actif, désactivation, retouche et rétablissement vérifiés.")
