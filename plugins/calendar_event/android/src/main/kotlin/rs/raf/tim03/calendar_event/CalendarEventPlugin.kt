package rs.raf.tim03.calendar_event

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.provider.CalendarContract
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/**
 * Opens the phone's calendar with a new event filled in. The owner saves the event there, so the app needs no
 * permission to read or write the calendar.
 */
class CalendarEventPlugin : FlutterPlugin, ActivityAware, CalendarApi {
    private lateinit var context: Context
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        CalendarApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        CalendarApi.setUp(binding.binaryMessenger, null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun addEvent(event: CalendarEventMessage): AddEventResult {
        val insert = Intent(Intent.ACTION_INSERT, CalendarContract.Events.CONTENT_URI)
            .putExtra(CalendarContract.Events.TITLE, event.title)
            .putExtra(CalendarContract.Events.DESCRIPTION, event.description)
            .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, event.startMillis)
            .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, event.endMillis)
        // Started from the activity, the calendar opens over the app and Back returns to it. Without an activity it
        // needs a task of its own.
        val starter = activity ?: context.also { insert.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        return try {
            starter.startActivity(insert)
            AddEventResult.OPENED
        } catch (e: ActivityNotFoundException) {
            // No app on the phone takes a new calendar event.
            AddEventResult.NOT_SUPPORTED
        }
    }
}
