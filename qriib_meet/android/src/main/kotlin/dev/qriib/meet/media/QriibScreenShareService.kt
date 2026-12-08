package dev.qriib.meet.media

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * Foreground service of type `mediaProjection` that must be running while the
 * screen is captured.
 *
 * Android 14+ only allows this service type to start *after* the user has
 * granted the screen-capture consent, so the Dart side requests the
 * `MediaProjection` permission first, then starts this service, then begins
 * the capture. [onStarted] lets the plugin wait until `startForeground` has
 * actually completed before the capture is requested.
 */
class QriibScreenShareService : Service() {
  companion object {
    private const val TAG = "QriibScreenShare"
    private const val CHANNEL_ID = "qriib_screen_share"
    private const val NOTIFICATION_ID = 6210

    /** Invoked on the main thread once the service is in the foreground (or failed). */
    @Volatile
    var onStarted: ((Boolean) -> Unit)? = null
  }

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    val succeeded = try {
      val notification = NotificationCompat.Builder(this, createNotificationChannel())
        .setContentTitle(applicationInfo.loadLabel(packageManager))
        .setContentText("Screen sharing is active")
        .setSmallIcon(applicationInfo.icon)
        .setOngoing(true)
        .build()
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        startForeground(
          NOTIFICATION_ID,
          notification,
          ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION,
        )
      } else {
        startForeground(NOTIFICATION_ID, notification)
      }
      true
    } catch (e: Exception) {
      // Never let a foreground-service failure take the whole app down.
      Log.w(TAG, "Could not enter foreground for screen share: ${e.message}")
      stopSelf()
      false
    }
    onStarted?.invoke(succeeded)
    onStarted = null
    return START_NOT_STICKY
  }

  private fun createNotificationChannel(): String {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val manager = getSystemService(NotificationManager::class.java)
      if (manager.getNotificationChannel(CHANNEL_ID) == null) {
        manager.createNotificationChannel(
          NotificationChannel(
            CHANNEL_ID,
            "Screen sharing",
            NotificationManager.IMPORTANCE_LOW,
          ),
        )
      }
    }
    return CHANNEL_ID
  }
}
