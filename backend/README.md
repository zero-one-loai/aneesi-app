# Aneesi — Laravel Control Plane & CDN Publisher (Scenario 2)

هذه الواجهة الخلفية مبنية بنهج **Control Plane + Static CDN** لضمان:
- تكلفة تشغيل **0 دولار** وتحمل ملايين المستخدمين عبر نشر ملفات `JSON` وحزم الصوتيات إلى **Cloudflare R2** أو **GitHub Releases + jsDelivr CDN**.
- العمل في اليمن وجميع دول العالم **بدون VPN**.
- عدم حاجة التطبيق للاتصال بالسيرفر في العمل اليومي (القرآن، الأذكار، مواقيت الصلاة، والقبلة كلها تعمل محلياً 100%).

## المسارات الأساسية
- `GET /api/v1/manifest` — يعيد أحدث رقم إصدار وإعدادات عامة وحزم القراء المتاحة.
- `POST /api/v1/admin/publish-cdn` — يولد ملف `manifest.json` ثابت وينشره إلى Cloudflare R2 / GitHub CDN.
