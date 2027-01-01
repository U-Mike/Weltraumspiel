# Nachgestellte Brille

Prueft `BrillenLeser.java` am PC ohne Brille: Sie verstummt, sperrt den Anschluss, meldet sich neu an, wird abgezogen und so weiter.
Die Dateien in `fakes` ersetzen Androids USB-Klassen. Gebraucht wird `android-all` von Robolectric (Maven, `org.robolectric:android-all`).

    javac -cp android-all.jar -d AUS $(find werkzeuge/brille_nachgestellt -name "*.java") android_modul/java/de/weltraumspiel/geraet/BrillenLeser.java
    java -cp AUS:android-all.jar de.weltraumspiel.geraet.Sim
