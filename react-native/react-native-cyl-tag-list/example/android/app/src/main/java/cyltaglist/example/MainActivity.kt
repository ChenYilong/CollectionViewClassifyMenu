package cyltaglist.example

import android.os.Bundle
import com.facebook.react.ReactActivity
import com.facebook.react.ReactActivityDelegate
import com.facebook.react.defaults.DefaultNewArchitectureEntryPoint.fabricEnabled
import com.facebook.react.defaults.DefaultReactActivityDelegate

class MainActivity : ReactActivity() {

  /**
   * Returns the name of the main component registered from JavaScript. This is used to schedule
   * rendering of the component.
   */
  override fun getMainComponentName(): String = "CylTagListExample"

  /**
   * Returns the instance of the [ReactActivityDelegate]. We use [DefaultReactActivityDelegate]
   * which allows you to enable New Architecture with a single boolean flags [fabricEnabled]
   */
  override fun createReactActivityDelegate(): ReactActivityDelegate =
      object : DefaultReactActivityDelegate(this, mainComponentName, fabricEnabled) {
        // Issue #9: `--ei cylPerfTags 10000 [--es cylPerfMode content]` opens the many-tags page (src/ManyTagsPage.tsx),
        // `--ei cylPerfAnimations 100` its many-animations mode.
        override fun getLaunchOptions(): Bundle? {
          val tags = intent.getIntExtra("cylPerfTags", 0)
          val animations = intent.getIntExtra("cylPerfAnimations", 0)
          if (tags <= 0 && animations <= 0) return null
          return Bundle().apply {
            putInt("cylPerfTags", tags)
            putInt("cylPerfAnimations", animations)
            putString("cylPerfMode", intent.getStringExtra("cylPerfMode") ?: "fill")
          }
        }
      }
}
