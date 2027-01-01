package de.weltraumspiel.geraet;

import android.app.Activity;
import android.os.Bundle;

/**
 * Tut nichts und ist nie zu sehen. Weil diese Activity im Manifest fuer die Brille angemeldet ist, bietet Android beim
 * Fragen "immer" an. Danach erteilt es die Erlaubnis bei jedem Anschliessen selbst und ruft nur kurz hier auf, das Spiel
 * startet davon nicht.
 */
public class BrilleActivity extends Activity {
	@Override
	protected void onCreate(Bundle zustand) {
		super.onCreate(zustand);
		finish();
	}
}
