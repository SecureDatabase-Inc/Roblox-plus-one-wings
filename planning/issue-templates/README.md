# Issue forms

GitHub only reads issue forms from <code>.github/ISSUE\_TEMPLATE/</code>. To turn these on, copy them there and commit:

~~~
mkdir .github\ISSUE_TEMPLATE
copy planning\issue-templates\*.yml .github\ISSUE_TEMPLATE\
git add .github && git commit -m "chore(github): enable issue forms" && git push org main
~~~
