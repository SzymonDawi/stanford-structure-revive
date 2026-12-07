package Util;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;

/**
 * Central place for locating bundled resources and the writable data folder.
 *
 * Originally the GUI used paths relative to the working directory ("bin/structure",
 * "images/...", "library/neighbor/..."), which only worked when launched from the
 * install folder. Packaged apps (e.g. a macOS .app) start elsewhere and their
 * contents are read-only, so:
 *
 *   home()    – read-only install folder holding bin/, images/, library/.
 *               -Dstructure.home=... overrides; otherwise the folder containing
 *               Structure.jar; otherwise the working directory.
 *   dataDir() – writable per-user folder (tree-plot scratch files).
 *               -Dstructure.data=... overrides; otherwise
 *               macOS:   ~/Library/Application Support/Structure
 *               Windows: %APPDATA%\Structure
 *               other:   $XDG_DATA_HOME/structure or ~/.local/share/structure
 */
public final class AppPaths {

	private static File home;
	private static File dataDir;

	private AppPaths() {
	}

	public static synchronized File home() {
		if (home == null) {
			home = locateHome();
		}
		return home;
	}

	private static File locateHome() {
		String prop = System.getProperty("structure.home");
		if (prop != null && prop.length() > 0) {
			return new File(prop).getAbsoluteFile();
		}
		try {
			File loc = new File(AppPaths.class.getProtectionDomain()
					.getCodeSource().getLocation().toURI());
			File dir = loc.isFile() ? loc.getParentFile() : loc;
			if (dir != null && new File(dir, "images").isDirectory()) {
				return dir;
			}
		} catch (Exception e) {
			// fall through to working directory
		}
		return new File(System.getProperty("user.dir")).getAbsoluteFile();
	}

	/** A file inside the install folder, e.g. resource("library/neighbor/NOTE"). */
	public static File resource(String relative) {
		return new File(home(), relative);
	}

	/** Path of a GUI image, for ImageIcon / Toolkit.getImage. */
	public static String image(String name) {
		return resource("images/" + name).getPath();
	}

	/** The STRUCTURE command-line kernel. */
	public static String kernel() {
		return resource("bin/structure").getPath();
	}

	/** The neighbor-joining tree program. */
	public static String neighbor() {
		return resource("library/neighbor/neighbor").getPath();
	}

	public static synchronized File dataDir() {
		if (dataDir == null) {
			dataDir = locateDataDir();
			dataDir.mkdirs();
		}
		return dataDir;
	}

	private static File locateDataDir() {
		String prop = System.getProperty("structure.data");
		if (prop != null && prop.length() > 0) {
			return new File(prop).getAbsoluteFile();
		}
		String os = System.getProperty("os.name", "").toLowerCase();
		String userHome = System.getProperty("user.home");
		if (os.startsWith("mac")) {
			return new File(userHome, "Library/Application Support/Structure");
		}
		if (os.startsWith("windows")) {
			String appData = System.getenv("APPDATA");
			return new File(appData != null ? appData : userHome, "Structure");
		}
		String xdg = System.getenv("XDG_DATA_HOME");
		File base = (xdg != null && xdg.length() > 0) ? new File(xdg)
				: new File(userHome, ".local/share");
		return new File(base, "structure");
	}

	/**
	 * Working folder for the neighbor program. neighbor reads and writes
	 * library/neighbor/plots/* and library/neighbor/fontfile relative to its
	 * working directory, so we mirror that layout inside dataDir() and run it
	 * there. Returns dataDir().
	 */
	public static File neighborWorkDir() {
		File work = dataDir();
		File plots = plotsDir();
		plots.mkdirs();
		File font = new File(work, "library/neighbor/fontfile");
		if (!font.exists()) {
			try {
				Files.copy(resource("library/neighbor/fontfile").toPath(),
						font.toPath(), StandardCopyOption.REPLACE_EXISTING);
			} catch (IOException e) {
				System.err.println("Could not copy neighbor fontfile: " + e);
			}
		}
		return work;
	}

	/** Writable folder holding tree-plot input/output files. */
	public static File plotsDir() {
		return new File(dataDir(), "library/neighbor/plots");
	}
}
