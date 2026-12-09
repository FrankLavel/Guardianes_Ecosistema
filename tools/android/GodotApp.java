// Copia versionada de android/build/src/main/java/com/godot/game/GodotApp.java (android/ está en .gitignore).
// Si se reinstala la plantilla de compilación de Android en Godot, vuelve a copiar este archivo allá.
/**************************************************************************/
/*  GodotApp.java                                                         */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

package com.godot.game;

import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;

import android.app.ActivityManager;
import android.graphics.Matrix;
import android.os.Bundle;
import android.util.Log;
import android.view.MotionEvent;
import android.view.SurfaceView;

import androidx.activity.EdgeToEdge;
import androidx.core.splashscreen.SplashScreen;

/**
 * Template activity for Godot Android builds.
 * Feel free to extend and modify this class for your custom logic.
 */
public class GodotApp extends GodotActivity {
	static {
		// .NET libraries.
		if (BuildConfig.FLAVOR.equals("mono")) {
			try {
				Log.v("GODOT", "Loading System.Security.Cryptography.Native.Android library");
				System.loadLibrary("System.Security.Cryptography.Native.Android");
			} catch (UnsatisfiedLinkError e) {
				Log.e("GODOT", "Unable to load System.Security.Cryptography.Native.Android library");
			}
		}
	}

	private final Runnable updateWindowAppearance = () -> {
		Godot godot = getGodot();
		if (godot != null) {
			godot.enableImmersiveMode(godot.isInImmersiveMode(), true);
			godot.enableEdgeToEdge(godot.isInEdgeToEdgeMode(), true);
			godot.setSystemBarsAppearance();
		}
	};

	@Override
	public void onCreate(Bundle savedInstanceState) {
		SplashScreen splashScreen = SplashScreen.installSplashScreen(this);
		EdgeToEdge.enable(this);
		super.onCreate(savedInstanceState);

		Godot godot = getGodot();
		if (godot != null && godot.getDisableGodotSplash()) {
			splashScreen.setKeepOnScreenCondition(() -> godot.getRunStatus() != Godot.RunStatus.STARTED);
		}
	}

	@Override
	public void onResume() {
		super.onResume();
		updateWindowAppearance.run();
	}

	// Guardianes: en equipos con poca memoria (tablets escolares) la GPU no alcanza a pintar 1920x1200 a 60 cuadros.
	// Se dibuja a menos resolución y Android la estira a toda la pantalla; los toques se escalan igual.
	private static final int LADO_CORTO_MAXIMO = 720;
	private static final long MEMORIA_EQUIPO_SENCILLO = 4500L * 1024 * 1024;
	private Matrix escalaToques;

	private void bajarResolucionSiHaceFalta() {
		Godot godot = getGodot();
		if (godot == null || godot.getRenderView() == null || escalaToques != null) {
			return;
		}
		ActivityManager.MemoryInfo memoria = new ActivityManager.MemoryInfo();
		((ActivityManager) getSystemService(ACTIVITY_SERVICE)).getMemoryInfo(memoria);
		SurfaceView vista = godot.getRenderView().getView();
		int ancho = vista.getWidth(), alto = vista.getHeight();
		int corto = Math.min(ancho, alto);
		if (memoria.totalMem > MEMORIA_EQUIPO_SENCILLO || corto <= LADO_CORTO_MAXIMO) {
			return;
		}
		float factor = (float) LADO_CORTO_MAXIMO / corto;
		int nuevoAncho = Math.round(ancho * factor), nuevoAlto = Math.round(alto * factor);
		escalaToques = new Matrix();
		escalaToques.setScale((float) nuevoAncho / ancho, (float) nuevoAlto / alto);
		vista.getHolder().setFixedSize(nuevoAncho, nuevoAlto);
		Log.i("GODOT", "Guardianes: resolucion reducida a " + nuevoAncho + "x" + nuevoAlto);
	}

	@Override
	public boolean dispatchTouchEvent(MotionEvent evento) {
		if (escalaToques == null) {
			return super.dispatchTouchEvent(evento);
		}
		MotionEvent copia = MotionEvent.obtain(evento);
		copia.transform(escalaToques);
		boolean usado = super.dispatchTouchEvent(copia);
		copia.recycle();
		return usado;
	}

	@Override
	public void onGodotMainLoopStarted() {
		super.onGodotMainLoopStarted();
		runOnUiThread(updateWindowAppearance);
		runOnUiThread(this::bajarResolucionSiHaceFalta);
	}

	@Override
	public void onGodotForceQuit(Godot instance) {
		if (!BuildConfig.FLAVOR.equals("instrumented")) {
			// For instrumented builds, we disable force-quitting to allow the instrumented tests to complete
			// successfully, otherwise they fail when the process crashes.
			super.onGodotForceQuit(instance);
		}
	}

	@Override
	protected boolean isPiPEnabled() {
		return true;
	}
}
