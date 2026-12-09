# treefmt runs the formatters of a file in ascending priority: automatic fixes first, then
# formatting, then checks that only report, so that checks see the final content.
{
  fix = 1;
  format = 2;
  lint = 3;
}
