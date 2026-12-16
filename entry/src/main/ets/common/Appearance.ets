// The app theme of Settings > Customization: the system's mode, or dark or light whatever the system's is, as the
// original's "App theme". Applied at once, and at each start once the settings are open.
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'Appearance';
/** The values of "App theme", in the order of its options. */
export const THEME_VALUES: string[] = ['system', 'dark', 'light'];

/** Sets the app's colour mode for the theme value; 'system' leaves the mode as the launch set it. */
export function applyTheme(context: common.Context, value: string, atStart: boolean): void {
  if (atStart && value === 'system') {
    return;
  }
  let mode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
  if (value === 'dark') {
    mode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  } else if (value === 'light') {
    mode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
  }
  try {
    context.getApplicationContext().setColorMode(mode);
  } catch (e) {
    hilog.error(0x0001, TAG, 'setColorMode failed: %{public}s', JSON.stringify(e));
  }
  if (value === 'system') {
    return;
  }
  // The status bar's text follows the system's mode; with a forced theme it follows the app's.
  let color = '';
  try {
    const argb = context.resourceManager.getColorByNameSync(value === 'dark' ? 'status_bar_on_dark' :
      'status_bar_on_light');
    color = `#${(argb >>> 0).toString(16).padStart(8, '0').toUpperCase()}`;
  } catch (e) {
    hilog.error(0x0001, TAG, 'status bar colour: %{public}s', JSON.stringify(e));
    return;
  }
  window.getLastWindow(context).then((w: window.Window) => {
    return w.setWindowSystemBarProperties({ statusBarContentColor: color });
  }).catch((e: Error) => {
    hilog.error(0x0001, TAG, 'status bar: %{public}s', JSON.stringify(e));
  });
}
