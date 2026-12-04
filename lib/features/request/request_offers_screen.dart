import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/services/image_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/category_image.dart';
import '../../core/widgets/remote_image.dart';
import '../../models/service_offer.dart';
import '../../models/service_order.dart';
import '../../models/technician.dart';
import '../../repositories/customer_repository.dart';
import '../home/home_cubit.dart';
import '../orders/orders_cubit.dart';

class RequestOffersScreen extends StatelessWidget {
  const RequestOffersScreen({super.key, required this.order});

  final ServiceOrder order;

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeCubit>().state;
    final category = home.categoryById(order.categoryId);
    final image = context.read<ImageService>().decode(order.problemImageBase64);
    return Scaffold(
      appBar: AppBar(title: const Text('عروض السعر')),
      body: StreamBuilder<List<ServiceOffer>>(
        stream: context.read<CustomerRepository>().watchOffers(order.id),
        builder: (context, snapshot) {
          final offers = snapshot.data ?? const <ServiceOffer>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: <Widget>[
                    if (category != null)
                      CategoryImage(category: category, size: 58)
                    else
                      const CircleAvatar(
                        radius: 29,
                        backgroundColor: AppColors.primarySoft,
                        child: Icon(Icons.handyman_rounded),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            category?.name ?? 'طلب خدمة',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            offers.isEmpty
                                ? 'طلبك ظاهر للفنيين المتاحين الآن'
                                : 'وصلك ${offers.length} عرض سعر',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'مفتوح للعروض',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              _RequestSummary(order: order, image: image),
              const SizedBox(height: 22),
              Row(
                children: <Widget>[
                  Text(
                    'عروض الفنيين',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  if (offers.isNotEmpty)
                    Text(
                      'مرتبة حسب السعر',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                _OffersMessage(
                  icon: Icons.cloud_off_outlined,
                  title: 'تعذر تحميل العروض',
                  description: 'راجع اتصال الإنترنت وافتح الصفحة مرة أخرى.',
                  color: AppColors.danger,
                )
              else if (offers.isEmpty)
                const _OffersMessage(
                  icon: Icons.hourglass_top_rounded,
                  title: 'مستنيين أول عرض',
                  description:
                      'الفنيين المتاحين في نفس التخصص شايفين طلبك، والعروض هتظهر هنا فورًا.',
                  color: AppColors.primary,
                )
              else
                ...offers.map(
                  (offer) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _OfferCard(
                      order: order,
                      offer: offer,
                      provider: home.technicianById(offer.providerId),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RequestSummary extends StatelessWidget {
  const _RequestSummary({required this.order, required this.image});

  final ServiceOrder order;
  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'تفاصيل طلبك',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            order.problem,
            style: const TextStyle(fontSize: 12, height: 1.6),
          ),
          if (image != null) ...<Widget>[
            const SizedBox(height: 11),
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.memory(
                image!,
                height: 165,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1),
          ),
          Row(
            children: <Widget>[
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.textMuted,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.date,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
              const Icon(
                Icons.schedule_rounded,
                color: AppColors.textMuted,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(order.time, style: const TextStyle(fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.order,
    required this.offer,
    required this.provider,
  });

  final ServiceOrder order;
  final ServiceOffer offer;
  final Technician? provider;

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<OrdersCubit>().state.actionLoading;
    final ratingLabel = provider == null
        ? 'جديد'
        : provider!.rating.toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              RemoteImage(
                url: provider?.imageUrl ?? '',
                base64Data: provider?.imageBase64,
                width: 55,
                height: 55,
                borderRadius: 15,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            provider?.name ?? 'فني مظبوط',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (provider?.isVerified == true) ...<Widget>[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified_rounded,
                            color: AppColors.primaryDark,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '★ $ratingLabel  •  ${provider?.completedJobs ?? 0} خدمة',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '${offer.price} ج.م',
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'عرض السعر',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              offer.note,
              style: const TextStyle(fontSize: 11, height: 1.55),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              _OfferTag(
                icon: Icons.schedule_rounded,
                label: 'الوصول خلال ${offer.estimatedArrivalMinutes} دقيقة',
              ),
              _OfferTag(
                icon: offer.includesMaterials
                    ? Icons.inventory_2_outlined
                    : Icons.info_outline_rounded,
                label: offer.includesMaterials
                    ? 'يشمل الخامات'
                    : 'الخامات غير مشمولة',
              ),
            ],
          ),
          const SizedBox(height: 13),
          FilledButton.icon(
            onPressed: loading ? null : () => _confirm(context),
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: Text('اختار العرض بـ ${offer.price} جنيه'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(49),
              backgroundColor: AppColors.navy,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد اختيار العرض'),
        content: Text(
          'هتختار عرض ${provider?.name ?? 'الفني'} بقيمة ${offer.price} جنيه. باقي الفنيين مش هيقدروا يقدموا عروض جديدة بعد التأكيد.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('راجع تاني'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأكيد العرض'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final success = await context.read<OrdersCubit>().acceptOffer(order, offer);
    if (!context.mounted) return;
    UiUtils.showSnackBar(
      context,
      success
          ? 'تم اختيار العرض وتأكيد الفني.'
          : context.read<OrdersCubit>().state.message ??
                'تعذر اختيار العرض.',
    );
  }
}

class _OfferTag extends StatelessWidget {
  const _OfferTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.primaryDark),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OffersMessage extends StatelessWidget {
  const _OffersMessage({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: color, size: 43),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
