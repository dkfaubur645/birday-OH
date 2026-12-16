// Screen "Settings": The settings, in the original's sections: Event Reminder (notification hour, additional notification days, favorites only, additional notification for favorites, group multiple notifications, separate time for additional notifications and its hour, remind before the weekend), App behavior (hide images, surname first, disable astrology, advanced overview, Feb 29 in non-leap years, delete search selection), Customization (app theme, vibration, hide navbar on scroll), Import and Export (export and share events, import a Birday backup, import events from contacts, auto export events) and Troubleshoot and extra (Angry Bird mode, Experimental, About). Each switch has its title and the description of its current state, as the original.
// Keep the root id 'page_Settings', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
// The original has no title bar on Settings: the AppBar is left out, as on Home. The five sections fold, one open.
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Size, Space, Type } from '../theme/Theme';
import { ContentDialog, Icons } from '../kit/Kit';
import { BottomNav } from '../common/BottomNav';
import { InsertEventSheet } from '../common/InsertEventSheet';
import { EventFormat } from '../common/EventFormat';
import { ReminderScheduler } from '../common/Reminders';
import { vibrateTap } from '../common/Haptics';
import { ADDITIONAL_DAYS, SettingsStore } from '../model/SettingsStore';
import { SwitchDef, SettingsSwitches } from '../components/settings/SettingsDefs';
import { SettingsSectionHeader, SettingsSwitchRow, SettingsTextRow } from '../components/settings/SettingsParts';
import { BackupRows } from '../components/settings/BackupRows';
import { ThemeRow } from '../components/settings/ThemeRow';
import { dayName, DaysChoice, TimeChoice, timeText } from '../components/settings/DaysChoice';

/** The names of the strings of the additional notification's days, in the order of ADDITIONAL_DAYS. */
const TAG = 'Settings';

@ComponentV2
export struct SettingsPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local open: string = 'reminders';
  @Local notifying: boolean = true;
  @Local hourDescription: string = '';
  @Local additionalDescription: string = '';
  @Local additionalHour: string = '';
  @Local sheetShown: boolean = false;
  @Local timeShown: boolean = false;
  @Local timeWhich: string = 'main';
  @Local pickDate: Date = new Date(2000, 0, 1, 8, 0);
  @Local daysShown: boolean = false;
  @Local chosenDays: number[] = [];
  private pickHour: number = 8;
  private pickMinute: number = 0;
  private busy: boolean = false;
  private store: SettingsStore = SettingsStore.getInstance();
  private sw: SettingsSwitches = new SettingsSwitches();

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    this.sw.all().forEach((d: SwitchDef) => {
      d.on = this.store.getFlag(d.key);
    });
    this.hourDescription = EventFormat.str('notification_hour_description', timeText(this.store.getTime('main')));
    this.additionalHour = timeText(this.store.getTime('additional'));
    this.additionalDescription = EventFormat.str('additional_notification_description',
      this.store.getAdditionalDays().map((d: number) => dayName(d)).join(', '));
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async onSwitch(def: SwitchDef, value: boolean): Promise<void> {
    vibrateTap();
    def.on = value;
    try {
      await this.store.setFlag(def.key, value);
    } catch (e) {
      hilog.error(0x0001, TAG, 'switch not saved: %{public}s', JSON.stringify(e));
      def.on = !value;
      this.toast(EventFormat.str('save_failed'));
    }
  }

  private openTime(which: string): void {
    const t = this.store.getTime(which);
    this.timeWhich = which;
    this.pickHour = t[0];
    this.pickMinute = t[1];
    this.pickDate = new Date(2000, 0, 1, t[0], t[1]);
    this.timeShown = true;
  }

  private onHourTap(): void {
    this.openTime('main');
  }

  // The system asks once; until the user allows it, Troubleshoot offers to ask (the original's row there opens
  // the battery settings, for notifications that do not arrive)
  private async allowNotifications(): Promise<void> {
    try {
      this.notifying = await ReminderScheduler.askToNotify();
      if (this.notifying) {
        this.store.requestReplan();
      }
    } catch (e) {
      hilog.warn(0x0001, TAG, 'notification permission: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str('settings_allow_notifications_failed'));
    }
  }

  private async saveTime(): Promise<void> {
    this.timeShown = false;
    try {
      await this.store.setTime(this.timeWhich, this.pickHour, this.pickMinute);
      this.reload();
    } catch (e) {
      hilog.error(0x0001, TAG, 'time not saved: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str('save_failed'));
    }
  }

  private openDays(): void {
    this.chosenDays = this.store.getAdditionalDays();
    this.daysShown = true;
  }

  private setDay(day: number, chosen: boolean): void {
    const rest = this.chosenDays.filter((d: number) => d !== day);
    this.chosenDays = chosen ? rest.concat([day]) : rest;
  }

  private async saveDays(): Promise<void> {
    this.daysShown = false;
    try {
      await this.store.setAdditionalDays(this.chosenDays);
      this.reload();
    } catch (e) {
      hilog.error(0x0001, TAG, 'days not saved: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str('save_failed'));
    }
  }

  @Builder
  remindersRows() {
    SettingsTextRow({
      title: $r('app.string.notification_hour_name'),
      description: this.hourDescription,
      eid: 'set_notif_time',
      valueId: 'set_notif_time_value',
      onTap: () => {
        this.onHourTap();
      }
    })
    SettingsTextRow({
      title: $r('app.string.additional_notification_name'),
      description: this.additionalDescription,
      eid: 'set_additional',
      onTap: () => {
        this.openDays();
      }
    })
    SettingsSwitchRow({
      def: this.sw.onlyFavorites,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.onlyFavorites, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.additionalFavorites,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.additionalFavorites, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.grouped,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.grouped, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.separate,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.separate, isOn);
      }
    })
    if (this.sw.separate.on) {
      SettingsTextRow({
        title: $r('app.string.additional_notification_hour'),
        description: this.additionalHour,
        eid: 'set_additional_time',
        onTap: () => {
          this.openTime('additional');
        }
      })
    }
    SettingsSwitchRow({
      def: this.sw.weekend,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.weekend, isOn);
      }
    })
  }

  @Builder
  behaviorRows() {
    SettingsSwitchRow({
      def: this.sw.hideImages,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.hideImages, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.surnameFirst,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.surnameFirst, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.disableAstrology,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.disableAstrology, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.advancedOverview,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.advancedOverview, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.feb28,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.feb28, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.deleteSearch,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.deleteSearch, isOn);
      }
    })
  }

  @Builder
  customizationRows() {
    ThemeRow()
    SettingsSwitchRow({
      def: this.sw.vibration,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.vibration, isOn);
      }
    })
    SettingsSwitchRow({
      def: this.sw.hideScroll,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.hideScroll, isOn);
      }
    })
  }

  @Builder
  backupRows() {
    BackupRows({
      autoExport: this.sw.autoExport,
      onAutoExport: (isOn: boolean) => {
        this.onSwitch(this.sw.autoExport, isOn);
      }
    })
  }

  @Builder
  troubleshootRows() {
    if (!this.notifying) {
      SettingsTextRow({
        title: $r('app.string.settings_allow_notifications'),
        description: $r('app.string.settings_allow_notifications_description'),
        eid: 'set_allow_notifications',
        onTap: () => {
          this.allowNotifications();
        }
      })
    }
    SettingsTextRow({
      title: $r('app.string.notification_sound_title'),
      description: $r('app.string.notification_sound_description'),
      eid: 'set_notif_sound',
      onTap: () => {
        ReminderScheduler.openSoundSettings().catch(() => {
          this.toast(EventFormat.str('settings_allow_notifications_failed'));
        });
      }
    })
    SettingsSwitchRow({
      def: this.sw.angryBird,
      onToggle: (isOn: boolean) => {
        this.onSwitch(this.sw.angryBird, isOn);
      }
    })
    SettingsTextRow({
      title: $r('app.string.experimental_settings_title'),
      description: $r('app.string.experimental_settings_description'),
      eid: 'set_experimental',
      onTap: () => {
        this.pathStack.pushPathByName('Experimental', '');
      }
    })
    SettingsTextRow({
      title: $r('app.string.about_title'),
      description: $r('app.string.about_description'),
      eid: 'set_about',
      onTap: () => {
        this.pathStack.pushPathByName('About', '');
      }
    })
  }

  @Builder
  timeContent() {
    TimeChoice({
      selected: this.pickDate,
      onPick: (hour: number, minute: number) => {
        this.pickHour = hour;
        this.pickMinute = minute;
      }
    })
  }

  @Builder
  daysContent() {
    DaysChoice({
      chosen: this.chosenDays,
      names: ADDITIONAL_DAYS.map((d: number) => dayName(d)),
      onSet: (day: number, on: boolean) => {
        this.setDay(day, on);
      }
    })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          Scroll() {
            Column() {
              SettingsSectionHeader({
                symbol: Icons.bellFilled,
                title: $r('app.string.events_notification_channel'),
                eid: 'sec_reminders',
                isOpen: this.open === 'reminders',
                onTap: () => {
                  this.open = 'reminders';
                }
              })
              if (this.open === 'reminders') {
                this.remindersRows()
              }
              SettingsSectionHeader({
                symbol: Icons.tune,
                title: $r('app.string.app_behavior'),
                eid: 'sec_behavior',
                isOpen: this.open === 'behavior',
                onTap: () => {
                  this.open = 'behavior';
                }
              })
              if (this.open === 'behavior') {
                this.behaviorRows()
              }
              SettingsSectionHeader({
                symbol: Icons.brush,
                title: $r('app.string.customization'),
                eid: 'sec_customization',
                isOpen: this.open === 'customization',
                onTap: () => {
                  this.open = 'customization';
                }
              })
              if (this.open === 'customization') {
                this.customizationRows()
              }
              SettingsSectionHeader({
                symbol: Icons.upload,
                title: $r('app.string.import_export'),
                eid: 'sec_backup',
                isOpen: this.open === 'backup',
                onTap: () => {
                  this.open = 'backup';
                }
              })
              if (this.open === 'backup') {
                this.backupRows()
              }
              SettingsSectionHeader({
                symbol: Icons.warning,
                title: $r('app.string.troubleshoot'),
                eid: 'sec_troubleshoot',
                isOpen: this.open === 'troubleshoot',
                onTap: () => {
                  this.open = 'troubleshoot';
                }
              })
              if (this.open === 'troubleshoot') {
                this.troubleshootRows()
              }
            }
            .width('100%')
          }
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
          .layoutWeight(1)
          .width('100%')

          BottomNav({
            current: 'settings',
            onHome: () => {
              this.pathStack.pop();
            },
            onFavorites: () => {
              this.pathStack.replacePathByName('Favorites', '');
            },
            onSettings: () => {
            },
            onAdd: () => {
              this.sheetShown = true;
            }
          })
        }
        .width('100%')
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

        ContentDialog({
          shown: this.timeShown,
          title: this.timeWhich === 'main' ? $r('app.string.notification_hour_name') :
          $r('app.string.additional_notification_hour'),
          confirmLabel: $r('app.string.kit_ok'),
          onConfirm: () => {
            this.saveTime();
          },
          onClose: () => {
            this.timeShown = false;
          },
          content: () => {
            this.timeContent();
          }
        })
        ContentDialog({
          shown: this.daysShown,
          title: $r('app.string.additional_notification_name'),
          confirmLabel: $r('app.string.kit_ok'),
          onConfirm: () => {
            this.saveDays();
          },
          onClose: () => {
            this.daysShown = false;
          },
          content: () => {
            this.daysContent();
          }
        })
        InsertEventSheet({
          shown: this.sheetShown,
          editing: null,
          onClose: () => {
            this.sheetShown = false;
          },
          onSaved: () => {
            this.sheetShown = false;
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .onShown(() => {
      this.reload();
      ReminderScheduler.canNotify().then((on: boolean) => {
        this.notifying = on;
      });
    })
    .id('page_Settings')
  }
}
