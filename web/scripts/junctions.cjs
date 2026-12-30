/* eslint-disable @typescript-eslint/no-require-imports -- preload scripts must be CommonJS */
// Windows without Developer Mode refuses symbolic links. Folder junctions and file copies need no permission.
const fs = require("node:fs"), path = require("node:path");
const resolve = (target, link) => path.resolve(path.dirname(String(link)), String(target));
const isFile = (p) => { try { return fs.statSync(p).isFile(); } catch { return false; } };
const sync = fs.symlinkSync, later = fs.promises.symlink;
fs.symlinkSync = (target, link, type) => {
  try { return sync(target, link, type); } catch (e) {
    if (e.code !== "EPERM") throw e;
    const full = resolve(target, link);
    return isFile(full) ? fs.copyFileSync(full, link) : sync(full, link, "junction");
  }
};
fs.promises.symlink = async (target, link, type) => {
  try { return await later(target, link, type); } catch (e) {
    if (e.code !== "EPERM") throw e;
    const full = resolve(target, link);
    return isFile(full) ? fs.promises.copyFile(full, link) : later(full, link, "junction");
  }
};
fs.symlink = function symlink(target, link, type, done) {
  if (typeof type === "function") [type, done] = [undefined, type];
  fs.promises.symlink(target, link, type).then(() => done(null), done);
};
require("node:module").syncBuiltinESMExports();
// A junction reads back as an absolute path. Real links here are relative, and the build copies them
// into another folder, so give back the relative form or the copy would point at the original.
const relative = (link, target) => path.isAbsolute(target) ? path.relative(path.dirname(path.resolve(String(link))), target) : target;
const read = fs.readlinkSync, readLater = fs.promises.readlink, readBack = fs.readlink;
fs.readlinkSync = (link, options) => relative(link, read(link, options));
fs.promises.readlink = async (link, options) => relative(link, await readLater(link, options));
fs.readlink = function readlink(link, options, done) {
  if (typeof options === "function") [options, done] = [undefined, options];
  readBack(link, options, (error, target) => done(error, error ? target : relative(link, target)));
};
require("node:module").syncBuiltinESMExports();
