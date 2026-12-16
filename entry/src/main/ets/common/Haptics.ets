// The original's short vibration when a button is pressed, while "Vibration" is on (its default).
import { vibrator } from '@kit.SensorServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SettingsStore } from '../model/SettingsStore';

export function vibrateTap(): void {
  if (!SettingsStore.getInstance().getFlag('vibration')) {
    return;
  }
  try {
    vibrator.startVibration({ type: 'time', duration: 20 }, { id: 0, usage: 'touch' }).catch((e: Error) => {
      hilog.warn(0x0001, 'Haptics', 'no vibration: %{public}s', JSON.stringify(e));
    });
  } catch (e) {
    hilog.warn(0x0001, 'Haptics', 'no vibration: %{public}s', JSON.stringify(e));
  }
}
