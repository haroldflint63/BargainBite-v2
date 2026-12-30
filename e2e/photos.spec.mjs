// A phone writes the place into a photo. No request may contain it.
import { expect, open, press, test } from './app.mjs';

/** One red pixel. */
const picture = Buffer.from(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDABsSFBcUERsXFhceHBsgKEIrKCUlKFE6PTBCYFVlZF9V' +
    'XVtqeJmBanGQc1tdhbWGkJ6jq62rZ4C8ybqmx5moq6T/2wBDARweHigjKE4rK06kbl1upKSkpKSk' +
    'pKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKT/wAARCAABAAEDASIA' +
    'AhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAX/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEB' +
    'AQAAAAAAAAAAAAAAAAAAAwX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCeAJbf' +
    '/9k=',
  'base64',
);

/** The JPEG block in which phones write the camera and the place. */
function placeAndCamera() {
  const camera = Buffer.from('TestPhone\0');
  const exif = Buffer.alloc(150);
  const entry = (at, tag, type, count) => {
    exif.writeUInt16BE(tag, at);
    exif.writeUInt16BE(type, at + 2);
    exif.writeUInt32BE(count, at + 4);
    return at + 8;
  };
  exif.write('MM\0*', 0, 'latin1');
  exif.writeUInt32BE(8, 4);
  exif.writeUInt16BE(2, 8);
  exif.writeUInt32BE(38, entry(10, 0x010f, 2, camera.length)); // Camera maker
  exif.writeUInt32BE(48, entry(22, 0x8825, 4, 1)); // Where the place starts
  camera.copy(exif, 38);
  exif.writeUInt16BE(4, 48);
  exif.write('N', entry(50, 1, 2, 2));
  exif.writeUInt32BE(102, entry(62, 2, 5, 3));
  exif.write('W', entry(74, 3, 2, 2));
  exif.writeUInt32BE(126, entry(86, 4, 5, 3));
  // Degrees, minutes and seconds, each as a fraction.
  for (const [i, part] of [34, 14, 30, 118, 31, 42].entries()) {
    exif.writeUInt32BE(part, 102 + i * 8);
    exif.writeUInt32BE(1, 106 + i * 8);
  }
  const block = Buffer.concat([Buffer.from('Exif\0\0'), exif]);
  const start = Buffer.from([0xff, 0xe1, 0, block.length + 2]);
  return Buffer.concat([start, block]);
}

const photo = Buffer.concat([picture.subarray(0, 2), placeAndCamera(), picture.subarray(2)]);

async function choosePantryPhoto(page, file) {
  await open(page, '/recipes/pantry');
  await press(page.getByRole('button', { name: 'Add from a photo or barcode' }));
  const asked = page.waitForEvent('filechooser');
  await press(page.getByRole('button', { name: 'Choose a photo' }));
  await (await asked).setFiles(file);
}

test('a photo is sent without its place and camera', async ({ page }) => {
  const sent = [];
  await page.route('**/api/ai/pantry', (route) => {
    sent.push(route.request().postDataJSON());
    return route.fulfill({
      json: { choices: [{ message: { content: '{"items":["eggs"]}' } }] },
    });
  });
  expect(photo.toString('latin1')).toContain('TestPhone');

  const file = { name: 'IMG_0001.jpg', mimeType: 'image/jpeg', buffer: photo };
  await choosePantryPhoto(page, file);
  await expect(page.getByRole('checkbox', { name: 'eggs' })).toBeVisible();

  expect(sent).toHaveLength(1);
  const [, data] = JSON.stringify(sent[0]).match(/data:image\/jpeg;base64,([^"]+)/);
  const received = Buffer.from(data, 'base64').toString('latin1');
  expect(received.startsWith('\xff\xd8')).toBe(true);
  expect(received).not.toMatch(/Exif|TestPhone/);
});

test('a format that the browser cannot redraw is not sent', async ({ page }) => {
  let sent = 0;
  await page.route('**/api/ai/**', (route) => {
    sent++;
    return route.abort();
  });
  await choosePantryPhoto(page, {
    name: 'IMG_0002.heic',
    mimeType: 'image/heic',
    buffer: Buffer.from('\0\0\0\x18ftypheic\0\0\0\0mif1heic TestPhone', 'latin1'),
  });
  await expect(page.getByText(/This browser cannot open that photo\./).first()).toBeVisible();
  expect(sent).toBe(0);
});

test('a photo that is gone gets the same answer', async ({ page }) => {
  await page.addInitScript(() => {
    URL.createObjectURL = () => 'blob:http://localhost/gone';
  });
  await choosePantryPhoto(page, { name: 'IMG_0003.jpg', mimeType: 'image/jpeg', buffer: photo });
  await expect(page.getByText(/This browser cannot open that photo\./).first()).toBeVisible();
});
