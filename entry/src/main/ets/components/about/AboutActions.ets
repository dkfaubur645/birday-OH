// What the About screen opens outside the app: a page in the browser, the mail client, the share panel. The links
// and the texts are the original's (its string resources dev_*, about_*), copied as they are.
import { common, Want, wantConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { EventFormat } from '../../common/EventFormat';

export const DEV_INSTAGRAM: string = 'https://www.instagram.com/minar.tastic/';
export const DEV_TELEGRAM: string = 'https://t.me/minartastic';
export const DEV_PLAY_STORE: string = 'https://play.google.com/store/apps/dev?id=7720251761301594831';
export const DEV_GITHUB: string = 'https://github.com/m-i-n-a-r';
export const DEV_SITE: string = 'https://minar-portfolio.web.app/';
export const DEV_EMAIL: string = 'minar.tastic@gmail.com';
export const PRIVACY_URL: string = 'https://minar-portfolio.web.app/birday/privacy/';
export const STORE_URL: string = 'https://play.google.com/store/apps/details?id=com.minar.birday';

/** Opens a link ('https://…' in the browser, 'mailto:…' in the mail client); false when no app takes it. */
export async function openUri(context: common.UIAbilityContext, uri: string): Promise<boolean> {
  try {
    const want: Want = {
      action: 'ohos.want.action.viewData',
      entities: ['entity.system.browsable'],
      uri: uri
    };
    await context.startAbility(want);
    return true;
  } catch (err) {
    hilog.warn(0x0001, 'About', 'no app opens the link: %{public}s', JSON.stringify(err));
    return false;
  }
}

/**
 * The text goes to the apps that take 'ohos.want.action.sendData' (the system lets the user pick one); when none
 * does it is copied to the clipboard. Returns what happened: 'shared', 'copied' or 'failed'.
 */
export async function shareApp(context: common.UIAbilityContext): Promise<string> {
  const text = EventFormat.str('about_share_text', STORE_URL);
  try {
    const params: Record<string, string> = {};
    params[wantConstant.Params.CONTENT_TITLE_KEY] = EventFormat.str('about_share_title');
    params[wantConstant.Params.SHARE_ABSTRACT_KEY] = text;
    params['ohos.extra.text'] = text;
    const want: Want = {
      action: 'ohos.want.action.sendData',
      type: 'text/plain',
      parameters: params
    };
    await context.startAbility(want);
    return 'shared';
  } catch (err) {
    hilog.warn(0x0001, 'About', 'no app takes the text: %{public}s', JSON.stringify(err));
  }
  try {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    await pasteboard.getSystemPasteboard().setData(data);
    return 'copied';
  } catch (err) {
    hilog.error(0x0001, 'About', 'copy failed: %{public}s', JSON.stringify(err));
    return 'failed';
  }
}
